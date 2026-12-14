#!/usr/bin/env Rscript

# --- locale: Windows R often starts in LC_CTYPE=C, which turns Chinese output
# --- into <U+XXXX> escapes. Switch to a locale that can represent Chinese so
# --- UTF-8 CSV output round-trips correctly.
.loc <- if (.Platform$OS.type == "windows") {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "Chinese"), silent = TRUE))
} else {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "C.UTF-8"), silent = TRUE))
}
if (identical(Sys.getlocale("LC_CTYPE"), "C"))
  warning("LC_CTYPE is 'C': Chinese labels may be written as <U+XXXX> escapes", call. = FALSE)

# =============================================================================
# NB-skill: heavy-metal source apportionment and restoration workflow for
#           agricultural land (staged runner).
#
# Stages: preprocess / assess / apportion / spatial / remediate / all
#
# Design rules (see SKILL.md):
#   * Only real functions; every signature is recorded in
#     references/02-api-map.md after being verified by running R.
#   * Every index formula is traceable to a source, see references/05-formulas.md
#   * Missing packages / columns / background values raise an explicit error or
#     an explicit skip message -- never silently ignored.
#   * Tables are written together with the fields that support any conclusion;
#     wording templates live in references/04-conclusions.md
#
# Source is ASCII-only on purpose: a Chinese Windows locale breaks UTF-8 source
# parsing. Chinese labels are written through \uXXXX escapes, figures use
# English labels so they render on any machine.
#
# Usage:
#   Rscript run_workflow.R --stage all --soil soil.csv --meta meta.csv \
#     --bg background.csv --remediation remediation.csv --outdir results --factors 3
# =============================================================================

suppressWarnings(suppressMessages(library(ggplot2)))

VERSION <- "1.0.0"

# ------------------------------- arguments ---------------------------------
args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) {
  i <- match(name, args)
  if (is.na(i) || i == length(args)) return(default)
  args[i + 1]
}
script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
script_dir <- if (length(script_arg)) {
  normalizePath(dirname(sub("^--file=", "", script_arg[1])), mustWork = FALSE)
} else getwd()
data_dir <- file.path(script_dir, "..", "data")

stage     <- opt("--stage", "all")
outdir    <- opt("--outdir", "results")
soil_f    <- opt("--soil")
meta_f    <- opt("--meta")
bg_f      <- opt("--bg")
rem_f     <- opt("--remediation")
n_factors <- as.integer(opt("--factors", NA))
unc_prop  <- as.numeric(opt("--unc_prop", 0.1))
mdl       <- as.numeric(opt("--mdl", 0.01))
font_fam  <- opt("--font", "")
k_nn      <- as.integer(opt("--knn", 4))
na_action <- opt("--na", "drop")
seed      <- as.integer(opt("--seed", 20261214))
nstart    <- as.integer(opt("--nstart", 20))

ALL_EL <- c("Cd", "Hg", "As", "Pb", "Cr", "Cu", "Ni", "Zn")
TRI <- c(Cd = 30, Hg = 40, As = 10, Pb = 5, Cr = 2, Cu = 5, Ni = 5, Zn = 1)  # Hakanson 1980

# Chinese labels via escapes (source stays ASCII)
L_OTHER   <- "\u5176\u4ed6"                  # qi ta
L_ALL     <- "\u5168\u90e8"                  # quan bu
C_PRIOR   <- "\u4f18\u5148\u4fdd\u62a4\u7c7b" # you xian bao hu lei
C_SAFE    <- "\u5b89\u5168\u5229\u7528\u7c7b" # an quan li yong lei
C_STRICT  <- "\u4e25\u683c\u7ba1\u63a7\u7c7b" # yan ge guan kong lei
R_LOW     <- "\u4f4e"
R_MID     <- "\u4e2d\u7b49"
R_HIGH    <- "\u8f83\u9ad8"
R_VHIGH   <- "\u5f88\u9ad8"
WARN      <- "\u26a0"

dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
figdir <- file.path(outdir, "figures"); dir.create(figdir, showWarnings = FALSE)
tabdir <- file.path(outdir, "tables");  dir.create(tabdir, showWarnings = FALSE)

say  <- function(...) cat(sprintf(...), "\n", sep = "")
step <- function(...) cat("\n[", format(Sys.time(), "%H:%M:%S"), "] ",
                          sprintf(...), "\n", sep = "")
save_fig <- function(p, name, w = 8, h = 5) {
  f <- file.path(figdir, paste0(name, ".pdf"))
  ggplot2::ggsave(f, p, width = w, height = h, device = "pdf")
  say("  figure -> %s", f)
}
write_out <- function(df, name) {
  f <- file.path(tabdir, paste0(name, ".csv"))
  utils::write.csv(df, f, row.names = FALSE, fileEncoding = "UTF-8")
  say("  table  -> %s (%d rows)", f, nrow(df))
  invisible(f)
}
theme_nb <- function() {
  th <- ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   strip.background = ggplot2::element_rect(fill = "grey92", colour = NA))
  if (nzchar(font_fam)) th <- th + ggplot2::theme(text = ggplot2::element_text(family = font_fam))
  th
}

# ------------------------------- input -------------------------------------
read_input <- function() {
  if (is.null(soil_f)) stop("missing --soil (needs sample_id and element columns)", call. = FALSE)
  soil <- utils::read.csv(soil_f, stringsAsFactors = FALSE, check.names = FALSE,
                          fileEncoding = "UTF-8-BOM")
  if (!"sample_id" %in% names(soil)) {
    alt <- grep("^(SampleID|sample|Sample|ID|id)$", names(soil), value = TRUE)
    if (length(alt)) names(soil)[names(soil) == alt[1]] <- "sample_id"
    else stop("soil table has no sample_id column", call. = FALSE)
  }
  els <- intersect(ALL_EL, names(soil))
  if (!length(els)) stop(sprintf("no element column found; expected any of: %s",
                                 paste(ALL_EL, collapse = "/")), call. = FALSE)
  meta <- NULL
  if (!is.null(meta_f)) {
    meta <- utils::read.csv(meta_f, stringsAsFactors = FALSE, check.names = FALSE,
                            fileEncoding = "UTF-8-BOM")
    if (!"sample_id" %in% names(meta)) stop("meta table has no sample_id column", call. = FALSE)
  }
  list(soil = soil, meta = meta, elements = els)
}

# --------------------------- 1. preprocessing ------------------------------
stage_preprocess <- function(dat) {
  step("stage 1/5 preprocessing")
  soil <- dat$soil; meta <- dat$meta; els <- dat$elements
  say("  %d samples, %d elements: %s", nrow(soil), length(els), paste(els, collapse = ", "))

  nd_n <- 0
  for (e in els) {
    v <- soil[[e]]
    if (!is.numeric(v)) {
      v <- as.character(v)
      is_nd <- grepl("^(ND|nd|N\\.D\\.|<|\u672a\u68c0\u51fa)", trimws(v))
      nd_n <- nd_n + sum(is_nd, na.rm = TRUE)
      v[is_nd] <- NA
      v <- suppressWarnings(as.numeric(v))
    }
    neg <- !is.na(v) & v < 0
    if (any(neg)) nd_n <- nd_n + sum(neg)
    v[neg] <- NA
    soil[[e]] <- v
  }
  if (nd_n > 0) {
    if (na_action == "mdl") {
      for (e in els) soil[[e]][is.na(soil[[e]])] <- mdl / 2
      say("  %d non-detects / negatives replaced by MDL/2 = %.4f (--na mdl)", nd_n, mdl / 2)
    } else {
      say("  %d non-detects / negatives kept as NA", nd_n)
    }
  }

  miss <- !stats::complete.cases(soil[, els, drop = FALSE])
  n_miss <- sum(miss)
  if (n_miss > 0) {
    say("  %d samples with missing element values", n_miss)
    if (na_action != "mdl") {
      soil <- soil[!miss, , drop = FALSE]
      say("  dropped, %d samples remain", nrow(soil))
    }
  }
  if (nrow(soil) < 10) stop("fewer than 10 valid samples, cannot continue", call. = FALSE)

  out_flag <- data.frame(sample_id = soil$sample_id)
  for (e in els) {
    v <- soil[[e]]; m <- stats::median(v); s <- stats::mad(v)
    z <- if (s > 0) (v - m) / s else rep(0, length(v))
    out_flag[[paste0(e, "_robustZ")]] <- round(z, 3)
    out_flag[[paste0(e, "_outlier")]] <- abs(z) > 3.5
  }
  n_out <- sum(as.matrix(out_flag[, grep("_outlier$", names(out_flag)), drop = FALSE]))
  say("  %d flagged as suspected outliers (robust z > 3.5), flagged not removed", n_out)

  big <- sapply(soil[els], function(v) max(v, na.rm = TRUE) > 1e5)
  if (any(big)) say("  WARNING: %s exceeds 1e5, check whether units are mg/kg",
                    paste(els[big], collapse = ", "))

  if (!is.null(meta)) {
    keep <- setdiff(names(meta), intersect(names(meta), names(soil)))
    soil <- merge(soil, meta[, c("sample_id", keep), drop = FALSE], by = "sample_id")
    say("  merged metadata columns: %s", paste(keep, collapse = ", "))
  }
  if (!"pH" %in% names(soil))
    say("  NOTE: no pH column; GB 15618-2018 limits are pH-banded and cannot be applied")
  if (!"land_type" %in% names(soil)) {
    say("  NOTE: no land_type column; screening value treated as '%s'", L_OTHER)
    soil$land_type <- L_OTHER
  }

  utils::write.csv(soil, file.path(outdir, "01_clean_soil.csv"),
                   row.names = FALSE, fileEncoding = "UTF-8")
  utils::write.csv(out_flag, file.path(tabdir, "preprocess_outlier_flags.csv"),
                   row.names = FALSE, fileEncoding = "UTF-8")

  desc <- do.call(rbind, lapply(els, function(e) {
    v <- soil[[e]]
    data.frame(element = e, n = length(v), min = min(v),
               q25 = as.numeric(stats::quantile(v, .25)), median = stats::median(v),
               mean = mean(v), q75 = as.numeric(stats::quantile(v, .75)),
               max = max(v), sd = stats::sd(v), cv = stats::sd(v) / mean(v))
  }))
  desc[, 3:10] <- lapply(desc[, 3:10], function(x) round(as.numeric(x), 4))
  write_out(desc, "preprocess_descriptive")

  long <- do.call(rbind, lapply(els, function(e)
    data.frame(element = factor(e, levels = els), value = soil[[e]])))
  p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$element, y = .data$value)) +
    ggplot2::geom_boxplot(outlier.size = 0.8, fill = "grey85") +
    ggplot2::scale_y_log10() +
    ggplot2::labs(x = NULL, y = "Concentration (mg/kg, log10)",
                  title = "Element concentration distribution") +
    theme_nb()
  save_fig(p, "01_distribution", 8, 4.2)

  say("  done: non-detects %d, samples with missing %d, outlier flags %d", nd_n, n_miss, n_out)
  soil
}

# --------------------------- 2. assessment ---------------------------------
lookup_std <- function(std, element, land_type, ph) {
  s <- std[std$element == element, , drop = FALSE]
  if (!nrow(s)) return(NA_real_)
  if ("land_type" %in% names(s)) {
    lt <- if (all(s$land_type == L_ALL)) L_ALL
          else if (land_type %in% s$land_type) land_type else L_OTHER
    s <- s[s$land_type == lt, , drop = FALSE]
  }
  if (!"ph_min_exclusive" %in% names(s)) return(s$value_mg_kg[1])
  hit <- which((is.na(s$ph_min_exclusive) | ph > s$ph_min_exclusive) &
                 (is.na(s$ph_max_inclusive) | ph <= s$ph_max_inclusive))
  if (!length(hit)) NA_real_ else s$value_mg_kg[hit[1]]
}

stage_assess <- function(soil, els) {
  step("stage 2/5 pollution assessment and ecological risk")
  scr_f <- file.path(data_dir, "GB15618-2018-screening.csv")
  int_f <- file.path(data_dir, "GB15618-2018-intervention.csv")
  if (!file.exists(scr_f) || !file.exists(int_f))
    stop(sprintf("standard tables not found under %s", data_dir), call. = FALSE)
  scr <- utils::read.csv(scr_f, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
  itv <- utils::read.csv(int_f, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
  say("  limits: GB 15618-2018 Table 1 (screening) / Table 3 (intervention)")

  bg <- NULL
  if (!is.null(bg_f)) {
    bg <- utils::read.csv(bg_f, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
    names(bg)[1:2] <- c("element", "background")
    bg$background <- as.numeric(bg$background)
    say("  background: %s (%d elements)", bg_f, nrow(bg))
  } else {
    say("  WARNING: no --bg; Igeo / EF / RI cannot be computed (they require local background)")
  }
  bgv <- function(e) if (is.null(bg)) NA_real_ else {
    v <- bg$background[bg$element == e]
    if (!length(v)) NA_real_ else v[1]
  }

  ph <- if ("pH" %in% names(soil)) as.numeric(soil$pH) else rep(NA_real_, nrow(soil))
  lt <- if ("land_type" %in% names(soil)) soil$land_type else rep(L_OTHER, nrow(soil))

  idx <- data.frame(sample_id = soil$sample_id, pH = ph, land_type = lt,
                    stringsAsFactors = FALSE)
  for (e in els) {
    c_i <- soil[[e]]
    s_i <- mapply(function(p, l) lookup_std(scr, e, l, p), ph, lt)
    b_i <- bgv(e)
    idx[[paste0(e, "_C")]] <- c_i
    idx[[paste0(e, "_S")]] <- s_i
    idx[[paste0(e, "_Pi")]] <- c_i / s_i
    idx[[paste0(e, "_Igeo")]] <- if (is.na(b_i)) NA_real_ else log2(c_i / (1.5 * b_i))
  }

  pi_mat <- as.matrix(idx[, paste0(els, "_Pi"), drop = FALSE])
  idx$Pi_mean <- rowMeans(pi_mat, na.rm = TRUE)
  idx$Pi_max  <- apply(pi_mat, 1, max, na.rm = TRUE)
  idx$Nemerow <- sqrt((idx$Pi_mean^2 + idx$Pi_max^2) / 2)

  has_bg <- !is.null(bg) && all(!is.na(sapply(els, bgv)))
  if (has_bg) {
    ri <- rep(0, nrow(soil))
    for (e in els) {
      tr <- if (e %in% names(TRI)) TRI[[e]] else NA_real_
      if (is.na(tr)) next
      ri <- ri + tr * soil[[e]] / bgv(e)
    }
    idx$RI <- round(ri, 1)
    idx$risk_level <- as.character(cut(idx$RI, c(-Inf, 150, 300, 600, Inf),
                                       labels = c(R_LOW, R_MID, R_HIGH, R_VHIGH)))
    say("  RI classes (Hakanson 1980): <150 low / 150-300 moderate / 300-600 high / >600 very high")
  }

  over_scr <- apply(pi_mat > 1, 1, any, na.rm = TRUE)
  over_int <- rep(FALSE, nrow(idx))
  for (e in intersect(els, itv$element)) {
    v_i <- mapply(function(p) lookup_std(itv, e, L_ALL, p), ph)
    over_int <- over_int | (soil[[e]] > v_i)
  }
  idx$class_GB15618 <- ifelse(over_int, C_STRICT,
                              ifelse(over_scr, C_SAFE, C_PRIOR))
  say("  land class per GB 15618-2018 clauses 6.1-6.3 (text in references/01-sources.md)")

  write_out(idx, "assess_indices")
  summ <- data.frame(
    element = els,
    mean_C = round(sapply(els, function(e) mean(soil[[e]])), 4),
    mean_Pi = round(sapply(els, function(e) mean(idx[[paste0(e, "_Pi")]], na.rm = TRUE)), 3),
    over_rate = round(sapply(els, function(e)
      mean(idx[[paste0(e, "_Pi")]] > 1, na.rm = TRUE)), 3),
    mean_Igeo = round(sapply(els, function(e)
      mean(idx[[paste0(e, "_Igeo")]], na.rm = TRUE)), 3),
    row.names = NULL
  )
  write_out(summ, "assess_element_summary")

  cls <- as.data.frame(table(idx$class_GB15618), stringsAsFactors = FALSE)
  names(cls) <- c("class_GB15618", "n")
  cls$pct <- round(cls$n / sum(cls$n), 3)
  write_out(cls, "assess_class_count")
  for (r in seq_len(nrow(cls)))
    say("  %s: %d (%.1f%%)", cls$class_GB15618[r], cls$n[r], 100 * cls$pct[r])

  p <- ggplot2::ggplot(summ, ggplot2::aes(x = stats::reorder(.data$element, -.data$mean_Pi),
                                          y = .data$mean_Pi)) +
    ggplot2::geom_col(fill = "grey40") +
    ggplot2::geom_hline(yintercept = 1, linetype = 2, colour = "red") +
    ggplot2::labs(x = NULL, y = "Mean single factor index (Pi)",
                  title = "Pollution level by element (dashed = screening value)") +
    theme_nb()
  save_fig(p, "02_pi_by_element", 7, 4)

  if (has_bg) {
    p2 <- ggplot2::ggplot(idx, ggplot2::aes(x = .data$RI)) +
      ggplot2::geom_histogram(bins = 15, fill = "grey40", colour = "white") +
      ggplot2::geom_vline(xintercept = c(150, 300, 600), linetype = 3, colour = "red") +
      ggplot2::labs(x = "Potential ecological risk index (RI)", y = "Count",
                    title = "RI distribution") + theme_nb()
    save_fig(p2, "02_ri_hist", 7, 4)
  }

  list(soil = soil, idx = idx, els = els, bg = bg, summary = summ, classes = cls)
}

# --------------------------- 3. apportionment ------------------------------
apcs_mlr <- function(X, k) {
  Z <- scale(X)
  pca <- stats::prcomp(Z, center = FALSE, scale. = FALSE)
  kk <- min(k, ncol(pca$rotation))
  load <- pca$rotation[, seq_len(kk), drop = FALSE]
  vr <- if (kk > 1) stats::varimax(load) else list(loadings = load, rotmat = diag(kk))
  L <- vr$loadings
  S <- pca$x[, seq_len(kk), drop = FALSE] %*% vr$rotmat
  z0 <- -colMeans(X) / apply(X, 2, stats::sd)
  s0 <- as.numeric(z0 %*% L)
  APCS <- sweep(S, 2, s0, "-")
  colnames(APCS) <- paste0("APCS", seq_len(kk))
  models <- lapply(seq_len(ncol(X)), function(j) {
    d <- data.frame(y = X[, j], APCS, check.names = FALSE)
    stats::lm(y ~ ., data = d)
  })
  names(models) <- colnames(X)
  list(loadings = L, apcs = APCS, models = models, k = kk)
}

pmf_als <- function(X, sigma, p, nstart = 20, seed = 1, maxit = 500, tol = 1e-6) {
  if (!requireNamespace("nnls", quietly = TRUE))
    stop("PMF requires nnls: install.packages('nnls')", call. = FALSE)
  set.seed(seed)
  n <- nrow(X); m <- ncol(X)
  best <- NULL
  for (s in seq_len(nstart)) {
    G <- matrix(stats::runif(n * p, 0.2, 1.0), n, p)
    # Initialise profiles with element-wise random weights on the mean spectrum:
    # starting every factor from the same shape makes factors collapse.
    Fm <- t(vapply(seq_len(p), function(k)
      colMeans(X) * stats::runif(m, 0.1, 3), numeric(m)))
    s0 <- rowSums(Fm); s0[s0 <= 0] <- 1
    Fm <- Fm / s0
    q_old <- Inf
    for (it in seq_len(maxit)) {
      for (i in seq_len(n))
        G[i, ] <- nnls::nnls(t(Fm / sigma[i, ]), X[i, ] / sigma[i, ])$x
      for (j in seq_len(m))
        Fm[, j] <- nnls::nnls(G / sigma[, j], X[, j] / sigma[, j])$x
      # G and F are only identifiable up to a scale factor; normalise each
      # profile to unit sum every iteration, otherwise the ALS can drift to Inf
      srow <- rowSums(Fm)
      dead <- !is.finite(srow) | srow <= 0
      if (any(dead)) {
        # a factor that collapsed to zero or non-finite: reseed it
        for (k in which(dead)) {
          Fm[k, ] <- colMeans(X) * stats::runif(m, 0.1, 3)
          G[, k] <- stats::runif(n, 0.2, 1.0)
        }
        srow <- rowSums(Fm)
      }
      Fraw <- Fm                    # keep the concentration-scale profile
      Fm <- Fm / srow
      G <- sweep(G, 2, srow, "*")
      q <- sum(((X - G %*% Fm) / sigma)^2)
      if (!is.finite(q)) { q <- Inf; break }
      if (is.finite(q_old) && abs(q_old - q) / (q + 1e-12) < tol) break
      q_old <- q
    }
    if (is.null(best) || q < best$Q)
      best <- list(G = G, F = Fm, Fraw = Fraw, Q = q, iters = it)
  }
  # Profiles are kept normalised to unit sum: in PMF the factor profile is a
  # composition and G carries the scale (same unit as X). Absolute apportioned
  # concentration per factor is G %*% F, exposed as $conc.
  Fout <- best$F
  colnames(Fout) <- colnames(X)
  rownames(Fout) <- paste0("Factor", seq_len(p))
  colnames(best$G) <- paste0("Factor", seq_len(p))
  list(G = best$G, F = Fout, Q = best$Q, iters = best$iters,
       conc = best$G %*% Fout)
}

stage_apportion <- function(st, k_user) {
  step("stage 3/5 source apportionment (PCA / APCS-MLR / PMF)")
  soil <- st$soil; els <- st$els
  X <- log(pmax(as.matrix(soil[, els, drop = FALSE]), mdl / 10))
  say("  input matrix: %d samples x %d elements (log-transformed)", nrow(X), ncol(X))

  cm <- stats::cor(X)
  write_out(data.frame(element = rownames(cm), round(cm, 3), check.names = FALSE),
            "apportion_correlation")
  pairs <- which(abs(cm) > 0.7 & upper.tri(cm), arr.ind = TRUE)
  say("  strongly correlated pairs (|r|>0.7): %s", if (!nrow(pairs)) "none" else
    paste(apply(pairs, 1, function(r) sprintf("%s-%s(%.2f)",
          rownames(cm)[r[1]], colnames(cm)[r[2]], cm[r[1], r[2]])), collapse = "; "))

  Z <- scale(X)
  pca <- stats::prcomp(Z, center = FALSE, scale. = FALSE)
  ev <- pca$sdev^2
  write_out(data.frame(PC = seq_along(ev), eigenvalue = round(ev, 3),
                       variance_pct = round(100 * ev / sum(ev), 2),
                       cumulative_pct = round(100 * cumsum(ev) / sum(ev), 2)),
            "apportion_pca_eigen")
  k_default <- max(1, sum(ev > 1))
  k <- if (is.na(k_user)) k_default else k_user
  if (k > ncol(X) - 1) stop("number of factors cannot exceed number of elements - 1", call. = FALSE)
  say("  components with eigenvalue > 1: %d; using k = %d (override with --factors)",
      k_default, k)

  vr <- stats::varimax(pca$rotation[, seq_len(k), drop = FALSE])
  lmat <- vr$loadings
  write_out(data.frame(element = rownames(lmat), round(unclass(lmat), 3),
                       check.names = FALSE), "apportion_pca_rotated_loadings")
  say("  loadings >0.5 mark the dominant elements of a factor; interpretation must be")
  say("  cross-checked against the local emission inventory, not asserted from loadings alone")

  am <- apcs_mlr(X, k)
  coefs <- do.call(rbind, lapply(names(am$models), function(e) {
    m <- am$models[[e]]; cf <- stats::coef(m)
    data.frame(element = e, term = names(cf), estimate = round(as.numeric(cf), 4),
               r2 = round(summary(m)$r.squared, 4), row.names = NULL)
  }))
  write_out(coefs, "apportion_apcs_mlr_coef")

  contrib <- do.call(rbind, lapply(names(am$models), function(e) {
    m <- am$models[[e]]; cf <- stats::coef(m)[-1]
    parts <- sweep(am$apcs, 2, cf, "*")
    total <- rowSums(parts) + stats::coef(m)[1]
    pct <- 100 * colMeans(parts) / mean(total)
    data.frame(element = e, factor = names(cf), contribution_pct = round(pct, 2),
               row.names = NULL)
  }))
  write_out(contrib, "apportion_apcs_mlr_contribution")

  Xc <- as.matrix(soil[, els, drop = FALSE])
  # uncertainty: proportional analytical error and detection limit combined in
  # quadrature (EPA PMF convention), not added linearly
  sig_c <- sqrt((unc_prop * abs(Xc))^2 + (mdl / 3)^2)
  pm <- pmf_als(Xc, sig_c, k, nstart = nstart, seed = seed)
  write_out(data.frame(source = rownames(pm$F), round(pm$F, 4), check.names = FALSE),
            "apportion_pmf_profiles")
  write_out(data.frame(sample_id = soil$sample_id, round(pm$G, 4), check.names = FALSE),
            "apportion_pmf_contributions")
  # apportioned concentration in mg/kg: contribution x unit-sum profile
  conc_df <- as.data.frame(pm$conc)
  names(conc_df) <- paste0("conc_", colnames(pm$conc))
  write_out(data.frame(sample_id = soil$sample_id, round(conc_df, 4), check.names = FALSE),
            "apportion_pmf_conc_by_factor")

  pred <- pm$G %*% pm$F
  q_exp <- nrow(Xc) * ncol(Xc) - k * (nrow(Xc) + ncol(Xc))
  diag_df <- data.frame(
    element = els,
    R2 = round(sapply(seq_along(els), function(j) stats::cor(Xc[, j], pred[, j])^2), 4),
    SN = round(sapply(seq_along(els), function(j) mean(Xc[, j]) / stats::sd(Xc[, j])), 2),
    Q_expected = q_exp,
    Q_model = round(pm$Q, 2),
    Q_ratio = round(pm$Q / q_exp, 3), row.names = NULL
  )
  write_out(diag_df, "apportion_pmf_diagnostics")
  say("  PMF: Q = %.1f, Q/Qexp = %.3f, min R2 = %.3f", pm$Q, pm$Q / q_exp, min(diag_df$R2))
  say("  %s PMF here is an in-house ALS implementation; for publication cross-check", WARN)
  say("    against EPA PMF 5.0 (see references/05-formulas.md)")

  long_l <- data.frame(
    element = rep(rownames(lmat), ncol(lmat)),
    factor = rep(colnames(lmat), each = nrow(lmat)),
    loading = as.vector(unclass(lmat))
  )
  p1 <- ggplot2::ggplot(long_l, ggplot2::aes(x = .data$factor, y = .data$element,
                                             fill = .data$loading)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::scale_fill_gradient2(low = "steelblue", mid = "white", high = "firebrick",
                                  midpoint = 0) +
    ggplot2::labs(x = NULL, y = NULL, fill = "Loading",
                  title = "Rotated PCA loadings") + theme_nb()
  save_fig(p1, "03_pca_loadings_heatmap", 6, 4.5)

  p2 <- ggplot2::ggplot(contrib, ggplot2::aes(x = .data$element, y = .data$contribution_pct,
                                              fill = .data$factor)) +
    ggplot2::geom_col() +
    ggplot2::labs(x = NULL, y = "Contribution (%)", fill = NULL,
                  title = "APCS-MLR source contribution") + theme_nb()
  save_fig(p2, "03_apcs_mlr_contribution", 8, 4.2)

  prof_long <- data.frame(
    element = rep(els, nrow(pm$F)),
    factor = rep(rownames(pm$F), each = length(els)),
    conc = as.vector(t(pm$F))
  )
  p3 <- ggplot2::ggplot(prof_long, ggplot2::aes(x = .data$element, y = .data$conc,
                                                fill = .data$factor)) +
    ggplot2::geom_col(position = "dodge") +
    ggplot2::labs(x = NULL, y = "Profile fraction (unit sum)", fill = NULL,
                  title = "PMF factor profiles") + theme_nb()
  save_fig(p3, "03_pmf_profiles", 9, 4.5)

  list(st = st, apcs = am, contrib = contrib, pmf = pm, k = k, diag = diag_df)
}

# --------------------------- 4. spatial pattern ----------------------------
stage_spatial <- function(ap) {
  step("stage 4/5 spatial pattern (Moran's I / semivariogram)")
  soil <- ap$st$soil
  if (!all(c("x", "y") %in% names(soil))) {
    say("  skipped: no x/y coordinate columns")
    return(ap)
  }
  if (!requireNamespace("spdep", quietly = TRUE))
    stop("spdep required: install.packages('spdep')", call. = FALSE)
  coords <- as.matrix(soil[, c("x", "y")])
  kk <- min(k_nn, nrow(coords) - 1)
  nb <- spdep::knn2nb(spdep::knearneigh(coords, k = kk))
  lw <- spdep::nb2listw(nb, style = "W", zero.policy = TRUE)
  say("  neighbours: KNN k=%d over %d samples", kk, nrow(coords))

  res <- do.call(rbind, lapply(ap$st$els, function(e) {
    v <- log(pmax(soil[[e]], mdl / 10))
    mt <- spdep::moran.test(v, lw, zero.policy = TRUE)
    data.frame(element = e, morans_I = round(as.numeric(mt$estimate[1]), 4),
               expected_I = round(as.numeric(mt$estimate[2]), 4),
               p_value = signif(mt$p.value, 4), row.names = NULL)
  }))
  write_out(res, "spatial_moran")
  top <- res$element[which.max(abs(res$morans_I))]
  say("  largest |I|: %s (I = %.3f, P = %.3g)", top,
      res$morans_I[res$element == top], res$p_value[res$element == top])

  if (requireNamespace("gstat", quietly = TRUE) && requireNamespace("sp", quietly = TRUE)) {
    d <- data.frame(x = soil$x, y = soil$y, z = log(pmax(soil[[top]], mdl / 10)))
    sp::coordinates(d) <- ~ x + y
    vg <- gstat::variogram(z ~ 1, d)
    fit_warn <- character()
    fit <- withCallingHandlers(
      try(gstat::fit.variogram(vg, gstat::vgm(c("Sph", "Exp", "Gau"))), silent = TRUE),
      warning = function(w) {
        fit_warn <<- c(fit_warn, conditionMessage(w))
        invokeRestart("muffleWarning")
      })
    vm <- if (!inherits(fit, "try-error") && nrow(fit) >= 2) as.character(fit$model)[2] else NA_character_
    if (!is.na(vm) && vm %in% c("Sph", "Exp", "Gau")) {
      write_out(data.frame(element = top, model = vm,
                           nugget = round(fit$psill[1], 4),
                           psill = round(fit$psill[2], 4),
                           range_m = round(fit$range[2], 1),
                           fit_warning = paste(unique(fit_warn), collapse = "; ")),
                    "spatial_variogram_fit")
      dd <- seq(0, max(vg$dist), length.out = 100)
      est <- if (vm == "Sph") {
        ifelse(dd <= fit$range[2],
               fit$psill[1] + fit$psill[2] * (1.5 * dd / fit$range[2] -
                                                0.5 * (dd / fit$range[2])^3),
               fit$psill[1] + fit$psill[2])
      } else if (vm == "Exp") {
        fit$psill[1] + fit$psill[2] * (1 - exp(-dd / fit$range[2]))
      } else {
        fit$psill[1] + fit$psill[2] * (1 - exp(-(dd / fit$range[2])^2))
      }
      p <- ggplot2::ggplot(vg, ggplot2::aes(x = .data$dist, y = .data$gamma)) +
        ggplot2::geom_point(size = 1.6) +
        ggplot2::geom_line(data = data.frame(dist = dd, gamma = est),
                           ggplot2::aes(x = .data$dist, y = .data$gamma),
                           colour = "firebrick") +
        ggplot2::labs(x = "Distance (m)", y = "Semivariance",
                      title = sprintf("Semivariogram: log(%s), %s model", top, vm)) +
        theme_nb()
      save_fig(p, "04_variogram", 6, 4)
    } else say("  semivariogram fit failed, skipped (other results unaffected)")
  } else say("  gstat/sp not installed, semivariogram skipped")

  p2 <- ggplot2::ggplot(soil, ggplot2::aes(x = .data$x, y = .data$y, size = .data[[top]])) +
    ggplot2::geom_point(alpha = 0.7, colour = "firebrick") +
    ggplot2::scale_size_continuous(name = paste0(top, " (mg/kg)")) +
    ggplot2::coord_equal() +
    ggplot2::labs(x = "x (m)", y = "y (m)",
                  title = sprintf("Spatial distribution (%s, Moran's I = %.2f)", top,
                                  res$morans_I[res$element == top])) +
    theme_nb()
  save_fig(p2, "04_spatial_bubble", 5.5, 4.8)
  ap
}

# --------------------------- 5. remediation effect -------------------------
stage_remediate <- function(ap) {
  step("stage 5/5 remediation / safe-use effect")
  if (is.null(rem_f)) {
    say("  skipped: no --remediation table")
    return(ap)
  }
  d <- utils::read.csv(rem_f, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
  need <- c("treatment", "available_before", "available_after", "grain_before", "grain_after")
  miss <- setdiff(need, names(d))
  if (length(miss)) stop(sprintf("remediation table missing columns: %s",
                                 paste(miss, collapse = ", ")), call. = FALSE)

  d$avail_drop_pct <- 100 * (d$available_before - d$available_after) / d$available_before
  d$grain_drop_pct <- 100 * (d$grain_before - d$grain_after) / d$grain_before
  if (all(c("biomass_before", "biomass_after") %in% names(d)))
    d$biomass_change_pct <- 100 * (d$biomass_after - d$biomass_before) / d$biomass_before

  ag <- stats::aggregate(cbind(avail_drop_pct, grain_drop_pct) ~ treatment, data = d, FUN = mean)
  ag[] <- lapply(ag, function(x) if (is.numeric(x)) round(x, 2) else x)
  n_rep <- table(d$treatment)
  ag$n <- as.integer(n_rep[ag$treatment])
  write_out(ag, "remediate_effect_by_treatment")
  for (r in seq_len(nrow(ag)))
    say("  %s (n=%d): available fraction -%.1f%%, grain concentration -%.1f%%",
        ag$treatment[r], ag$n[r], ag$avail_drop_pct[r], ag$grain_drop_pct[r])

  ctrl <- unique(d$treatment)[1]
  ck <- d$avail_drop_pct[d$treatment == ctrl]
  tt <- do.call(rbind, lapply(setdiff(unique(d$treatment), ctrl), function(t) {
    x <- d$avail_drop_pct[d$treatment == t]
    if (length(x) < 2 || length(ck) < 2) return(NULL)
    p <- try(stats::t.test(x, ck)$p.value, silent = TRUE)
    data.frame(treatment = t, control = ctrl, mean_drop_treat = round(mean(x), 2),
               mean_drop_control = round(mean(ck), 2),
               p_value = if (inherits(p, "try-error")) NA_real_ else signif(p, 4),
               n = length(x), row.names = NULL)
  }))
  if (!is.null(tt)) {
    write_out(tt, "remediate_vs_control")
    say("  %s few replicates per treatment; Welch t-test is indicative only,", WARN)
    say("    use a linear mixed model for formal inference")
  }

  long <- rbind(
    data.frame(treatment = d$treatment, metric = "Available fraction",
               drop_pct = d$avail_drop_pct),
    data.frame(treatment = d$treatment, metric = "Grain concentration",
               drop_pct = d$grain_drop_pct)
  )
  p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$treatment, y = .data$drop_pct,
                                          fill = .data$metric)) +
    ggplot2::geom_boxplot() +
    ggplot2::geom_hline(yintercept = 0, linetype = 2) +
    ggplot2::labs(x = NULL, y = "Reduction relative to before (%)", fill = NULL,
                  title = "Remediation effect") + theme_nb()
  save_fig(p, "05_remediation_effect", 7, 4.2)
  ap
}

# ------------------------------- summary -----------------------------------
write_summary <- function(st, ap) {
  f <- file.path(outdir, "00_workflow_summary.md")
  con <- file(f, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  w <- function(...) writeLines(sprintf(...), con)
  w("# Workflow summary (NB-skill v%s)", VERSION)
  w("")
  w("- run at: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
  w("- samples: %d", nrow(st$soil))
  w("- elements: %s", paste(st$els, collapse = ", "))
  w("")
  w("## Pollution assessment")
  w("")
  w("| element | mean (mg/kg) | mean Pi | share > screening | mean Igeo |")
  w("|---|---|---|---|---|")
  for (r in seq_len(nrow(st$summary)))
    w("| %s | %s | %s | %s | %s |", st$summary$element[r], st$summary$mean_C[r],
      st$summary$mean_Pi[r], st$summary$over_rate[r], st$summary$mean_Igeo[r])
  w("")
  w("Land classes (GB 15618-2018): %s",
    paste(sprintf("%s = %d", st$classes$class_GB15618, st$classes$n), collapse = "; "))
  if (!is.null(ap)) {
    w("")
    w("## Source apportionment")
    w("")
    w("- number of factors k = %d", ap$k)
    w("- PMF: Q/Qexp = %.3f, min R2 = %.3f",
      ap$pmf$Q / ap$diag$Q_expected[1], min(ap$diag$R2))
    w("")
    w("APCS-MLR contribution, percent:")
    w("")
    w("| element | factor | contribution |")
    w("|---|---|---|")
    for (r in seq_len(nrow(ap$contrib)))
      w("| %s | %s | %s |", ap$contrib$element[r], ap$contrib$factor[r],
        ap$contrib$contribution_pct[r])
  }
  w("")
  w("> Wording templates and mandatory limitations: references/04-conclusions.md")
  say("\n  summary -> %s", f)
}

# ------------------------------- main --------------------------------------
main <- function() {
  say("NB-skill v%s | stage = %s | outdir = %s", VERSION, stage,
      normalizePath(outdir, mustWork = FALSE))
  dat <- read_input()
  st <- list(soil = dat$soil, els = dat$elements)
  if (stage %in% c("preprocess", "all")) st$soil <- stage_preprocess(dat)
  if (stage %in% c("assess", "all")) st <- stage_assess(st$soil, st$els)
  ap <- NULL
  if (stage %in% c("apportion", "spatial", "remediate", "all")) {
    ap <- stage_apportion(st, n_factors)
    ap <- stage_spatial(ap)
    ap <- stage_remediate(ap)
  }
  if (!is.null(st$summary)) write_summary(st, ap)
  base::writeLines(utils::capture.output(utils::sessionInfo()),
                    file.path(outdir, "sessionInfo.txt"))
  say("\nDone. output dir: %s", normalizePath(outdir, mustWork = FALSE))
  say("  %d tables, %d figures", length(list.files(tabdir, pattern = "\\.csv$")),
      length(list.files(figdir, pattern = "\\.pdf$")))
  invisible(NULL)
}

main()
