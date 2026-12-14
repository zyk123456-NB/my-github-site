#!/usr/bin/env Rscript
# -----------------------------------------------------------------------------
# Recovery check against a known ground truth.
#
# Only meaningful for SIMULATED data (data/demo/truth_profiles.csv exists there
# and cannot exist for real monitoring data). Use it to show that the
# apportionment step recovers the sources that were actually mixed in, instead
# of just producing plausible-looking numbers.
#
# Usage:
#   Rscript validate_recovery.R \
#     --truth data/demo/truth_profiles.csv \
#     --truth-g data/demo/truth_contributions.csv \
#     --profiles results/tables/apportion_pmf_profiles.csv \
#     --g results/tables/apportion_pmf_contributions.csv
# -----------------------------------------------------------------------------

.loc <- if (.Platform$OS.type == "windows") {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "Chinese"), silent = TRUE))
} else {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "C.UTF-8"), silent = TRUE))
}

args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) {
  i <- match(name, args)
  if (is.na(i) || i == length(args)) return(default)
  args[i + 1]
}
truth_f <- opt("--truth", "data/demo/truth_profiles.csv")
truthg_f <- opt("--truth-g", "data/demo/truth_contributions.csv")
prof_f <- opt("--profiles", "results/tables/apportion_pmf_profiles.csv")
g_f <- opt("--g", "results/tables/apportion_pmf_contributions.csv")
out_f <- opt("--out", "")

rd <- function(f) utils::read.csv(f, stringsAsFactors = FALSE, check.names = FALSE,
                                  fileEncoding = "UTF-8-BOM")
truth <- rd(truth_f)
prof <- rd(prof_f)
els <- intersect(names(truth), names(prof))
els <- setdiff(els, c("source", "Factor"))
if (!length(els)) stop("no shared element columns between truth and profiles", call. = FALSE)

T <- as.matrix(truth[, els]); rownames(T) <- truth$source
P <- as.matrix(prof[, els]);  rownames(P) <- prof$source

# Cosine-like similarity on profiles (scale free), plus Pearson r
sim <- outer(seq_len(nrow(T)), seq_len(nrow(P)), Vectorize(function(i, j) {
  stats::cor(as.numeric(T[i, ]), as.numeric(P[j, ]))
}))
dimnames(sim) <- list(rownames(T), rownames(P))

best <- apply(sim, 1, function(v) colnames(sim)[which.max(v)])
best_r <- apply(sim, 1, max)
res <- data.frame(true_source = rownames(T), matched_factor = best,
                  profile_r = round(best_r, 4), row.names = NULL)
dup <- duplicated(res$matched_factor)
if (any(dup)) {
  res$note <- ifelse(dup, "same factor claimed by more than one true source", "")
} else res$note <- ""

cat("\n--- profile recovery (Pearson r across elements) ---\n")
print(res, row.names = FALSE)
cat("\nfull similarity matrix:\n")
print(round(sim, 3))

ok <- all(res$profile_r >= 0.8) && !any(dup)
cat("\nVerdict:", if (ok) "PASS" else "CHECK",
    "- criterion: every true source recovered with r >= 0.8 and one-to-one matching\n")

# Contributions: relative shares per sample
if (file.exists(truthg_f) && file.exists(g_f)) {
  Tg <- rd(truthg_f); Gg <- rd(g_f)
  cg <- grep("^S[0-9]+$", names(Tg), value = TRUE)
  cf <- grep("^Factor[0-9]+$", names(Gg), value = TRUE)
  if (length(cg) && length(cf)) {
    Tn <- as.matrix(Tg[, cg, drop = FALSE]); Tn <- Tn / rowSums(Tn)
    Gn <- as.matrix(Gg[, cf, drop = FALSE]); Gn <- Gn / rowSums(Gn)
    cc <- stats::cor(Tn, Gn)
    cat("\n--- contribution share correlation (true source x recovered factor) ---\n")
    print(round(cc, 3))
    res$contribution_r <- apply(cc, 1, max)
  }
}

if (nzchar(out_f)) {
  utils::write.csv(res, out_f, row.names = FALSE, fileEncoding = "UTF-8")
  cat("\nwritten:", out_f, "\n")
}
