#!/usr/bin/env Rscript
# -----------------------------------------------------------------------------
# Environment self-check for NB-skill.
# Verifies R version, required packages, bundled standard tables, and that the
# data files parse. Exits non-zero if something essential is missing.
#
# Usage: Rscript check_env.R
# -----------------------------------------------------------------------------

.loc <- if (.Platform$OS.type == "windows") {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "Chinese"), silent = TRUE))
} else {
  suppressWarnings(try(Sys.setlocale("LC_CTYPE", "C.UTF-8"), silent = TRUE))
}

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(script_arg)) normalizePath(dirname(sub("^--file=", "", script_arg[1]))) else getwd()
data_dir <- file.path(here, "..", "data")

ok <- TRUE
chk <- function(label, pass, detail = "") {
  cat(sprintf("[%s] %-34s %s\n", if (pass) "OK  " else "FAIL", label, detail))
  if (!pass) ok <<- FALSE
}

cat("== R ==", "\n")
chk("R >= 4.2", getRversion() >= "4.2", as.character(getRversion()))
chk("LC_CTYPE can hold Chinese", !identical(Sys.getlocale("LC_CTYPE"), "C"),
    Sys.getlocale("LC_CTYPE"))

cat("\n== packages ==\n")
essential <- c("ggplot2", "nnls")                 # needed by apportionment
optional  <- c("spdep", "gstat", "sp")
for (p in essential) {
  chk(p, requireNamespace(p, quietly = TRUE), "essential")
}
for (p in optional) {
  have <- requireNamespace(p, quietly = TRUE)
  cat(sprintf("[%s] %-34s %s\n", if (have) "OK  " else "MISS", p,
              if (have) as.character(utils::packageVersion(p)) else "optional, feature skipped"))
}
if (!requireNamespace("nnls", quietly = TRUE))
  cat("\n  install.packages('nnls')  # required for PMF\n")

cat("\n== bundled standard tables ==\n")
for (f in c("GB15618-2018-screening.csv", "GB15618-2018-intervention.csv")) {
  p <- file.path(data_dir, f)
  pass <- file.exists(p)
  chk(f, pass, if (pass) sprintf("%d rows", nrow(utils::read.csv(p, fileEncoding = "UTF-8-BOM"))) else p)
}
scr <- file.path(data_dir, "GB15618-2018-screening.csv")
if (file.exists(scr)) {
  d <- utils::read.csv(scr, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
  chk("screening table columns", all(c("element", "land_type", "ph_min_exclusive",
                                       "ph_max_inclusive", "value_mg_kg") %in% names(d)),
      paste(names(d), collapse = ","))
  chk("8 basic elements present",
      all(c("Cd", "Hg", "As", "Pb", "Cr", "Cu", "Ni", "Zn") %in% d$element),
      paste(sort(unique(d$element)), collapse = ","))
  chk("land_type labels decoded",
      any(d$land_type %in% c("\u6c34\u7530", "\u5176\u4ed6")),
      paste(unique(d$land_type), collapse = "/"))
}

cat("\n== scripts ==\n")
for (f in c("run_workflow.R", "make_demo_data.R", "validate_recovery.R")) {
  chk(f, file.exists(file.path(here, f)), "")
}

cat("\n", if (ok) "All essential checks passed.\n" else "Some essential checks FAILED.\n", sep = "")
if (!ok) quit(status = 1)
