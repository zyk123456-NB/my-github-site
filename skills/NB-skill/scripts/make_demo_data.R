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

# -----------------------------------------------------------------------------
# Generate SIMULATED data for self-test and method validation.
#
#   This is NOT real monitoring data. It exists to
#     (1) smoke-test the whole workflow, and
#     (2) check whether APCS-MLR / PMF recover known source profiles
#         (recovery check with a ground truth).
#
# Source code is ASCII-only on purpose: Chinese Windows locale breaks UTF-8
# source parsing. Any Chinese output is written through \uXXXX escapes.
#
# Usage: Rscript make_demo_data.R --outdir data/demo
# -----------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
opt <- function(flag, default = NULL) {
  i <- match(flag, args)
  if (is.na(i) || i == length(args)) return(default)
  args[i + 1]
}
outdir <- opt("--outdir", "data/demo")
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)

set.seed(20261214)

elements <- c("Cd", "Hg", "As", "Pb", "Cr", "Cu", "Ni", "Zn")
n <- 60

# Known source profiles (simulated values, mg/kg; NOT literature measurements)
profiles <- rbind(
  S1_parent_material  = c(Cd = 0.08, Hg = 0.02, As = 10, Pb = 12,  Cr = 65, Cu = 10, Ni = 28, Zn = 50),
  S2_agri_input       = c(Cd = 0.45, Hg = 0.02, As = 4,  Pb = 5,   Cr = 6,  Cu = 65, Ni = 5,  Zn = 160),
  S3_industry_traffic = c(Cd = 0.15, Hg = 0.35, As = 18, Pb = 110, Cr = 35, Cu = 18, Ni = 15, Zn = 70)
)

# Sample coordinates on a 1 km grid; source 3 is stronger near the NW corner
grid_xy <- expand.grid(x = seq(0, 7000, by = 1000), y = seq(0, 7000, by = 1000))
xy <- grid_xy[sample(nrow(grid_xy), n), ]
row.names(xy) <- NULL
d_nw <- sqrt((xy$x - 0)^2 + (xy$y - 7000)^2) / max(sqrt(xy$x^2 + (xy$y - 7000)^2))
w_ind <- 0.4 + 0.6 * (1 - d_nw)

G <- cbind(
  S1 = rlnorm(n, meanlog = log(1.0), sdlog = 0.15),
  S2 = rlnorm(n, meanlog = log(0.55), sdlog = 0.55),
  S3 = w_ind * rlnorm(n, meanlog = log(1.2), sdlog = 0.35)
)

X <- G %*% profiles
X <- X * exp(matrix(rnorm(n * length(elements), 0, 0.08), n, length(elements)))
colnames(X) <- elements
X[X < 0] <- 0.01

soil <- data.frame(sample_id = sprintf("S%02d", seq_len(n)), round(X, 3), check.names = FALSE)

# Chinese land-use labels via escapes: shuitian / qita
lt_water <- "\u6c34\u7530"
lt_other <- "\u5176\u4ed6"
ph <- round(runif(n, 5.0, 7.8), 1)
land_type <- ifelse(runif(n) < 0.6, lt_water, lt_other)

meta <- data.frame(
  sample_id = soil$sample_id,
  x = xy$x, y = xy$y,
  pH = ph,
  land_type = land_type,
  group = ifelse(ph < 6.5, "acid", "neutral_alkaline"),
  stringsAsFactors = FALSE
)

bg <- data.frame(element = elements, background = as.numeric(profiles["S1_parent_material", ]))

trt <- rep(c("CK", "Lime", "Biochar"), each = 4)
rem <- data.frame(
  plot_id = sprintf("P%02d", seq_along(trt)),
  treatment = trt,
  element = "Cd",
  soil_total = round(runif(length(trt), 0.5, 0.9), 2),
  available_before = round(runif(length(trt), 0.20, 0.32), 3),
  available_after = NA_real_,
  grain_before = round(runif(length(trt), 0.06, 0.12), 3),
  grain_after = NA_real_,
  biomass_before = round(runif(length(trt), 8.0, 9.5), 2),
  biomass_after = NA_real_,
  stringsAsFactors = FALSE
)
eff_av <- c(CK = 0.97, Lime = 0.65, Biochar = 0.75)
eff_gr <- c(CK = 0.98, Lime = 0.70, Biochar = 0.80)
for (i in seq_len(nrow(rem))) {
  rem$available_after[i] <- round(rem$available_before[i] * eff_av[[rem$treatment[i]]] *
                                    rlnorm(1, 0, 0.05), 3)
  rem$grain_after[i] <- round(rem$grain_before[i] * eff_gr[[rem$treatment[i]]] *
                                rlnorm(1, 0, 0.05), 3)
  rem$biomass_after[i] <- round(rem$biomass_before[i] * rlnorm(1, 0, 0.04), 2)
}

write.csv(soil, file.path(outdir, "soil.csv"), row.names = FALSE, fileEncoding = "UTF-8")
write.csv(meta, file.path(outdir, "meta.csv"), row.names = FALSE, fileEncoding = "UTF-8")
write.csv(bg, file.path(outdir, "background.csv"), row.names = FALSE, fileEncoding = "UTF-8")
write.csv(rem, file.path(outdir, "remediation.csv"), row.names = FALSE, fileEncoding = "UTF-8")

truth <- as.data.frame(profiles, check.names = FALSE)
truth$source <- row.names(profiles)
write.csv(truth[, c("source", elements)], file.path(outdir, "truth_profiles.csv"),
          row.names = FALSE, fileEncoding = "UTF-8")
write.csv(data.frame(sample_id = soil$sample_id, round(G, 4), check.names = FALSE),
          file.path(outdir, "truth_contributions.csv"), row.names = FALSE, fileEncoding = "UTF-8")

cat("Simulated data written to:", normalizePath(outdir), "\n")
cat("  samples:", n, " elements:", length(elements), " sources:", nrow(profiles), "\n")
cat("  Simulated data for method validation only; not real measurements.\n")
