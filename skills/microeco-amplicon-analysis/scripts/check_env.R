#!/usr/bin/env Rscript
# 环境和文档自检。用法：
#   Rscript check_env.R
# 输出：R 版本、microeco 版本、可选依赖状态、本地教程是否可访问。

doc_dir <- Sys.getenv("MICROECO_DOCS",
  unset = "C:/Users/admin/.workbuddy/references/microeco_tutorial")

cat("== R ==\n")
cat(R.version.string, "\n")
cat("libPaths:\n"); cat(paste0("  ", .libPaths(), collapse = "\n"), "\n\n")

cat("== microeco ==\n")
ok <- requireNamespace("microeco", quietly = TRUE)
if (ok) {
  cat("installed:", as.character(utils::packageVersion("microeco")), "\n")
  d <- data(package = "microeco")$results
  cat("bundled datasets:", paste(d[, "Item"], collapse = ", "), "\n")
} else {
  cat("NOT installed -> install.packages(\"microeco\")\n")
}
if (requireNamespace("file2meco", quietly = TRUE)) {
  cat("file2meco:", as.character(utils::packageVersion("file2meco")), "\n")
} else {
  cat("file2meco: not installed (only needed for QIIME2/HUMAnN import)\n")
}
cat("\n")

cat("== tutorial docs ==\n")
rmd <- list.files(doc_dir, pattern = "\\.Rmd$", full.names = TRUE)
if (dir.exists(doc_dir) && length(rmd) > 0) {
  cat("path:", doc_dir, "\n")
  cat("Rmd chapters:", length(rmd), "\n")
  cat("prerequisite_packages.tsv:",
      file.exists(file.path(doc_dir, "prerequisite_packages.tsv")), "\n")
} else {
  cat("MISSING at", doc_dir, "\n")
  cat("fix: git clone --depth 1 https://github.com/ChiLiubio/microeco_tutorial.git ", doc_dir, "\n")
}
cat("\n")

cat("== optional packages (from prerequisite_packages.tsv) ==\n")
tsv <- file.path(doc_dir, "prerequisite_packages.tsv")
if (file.exists(tsv)) {
  p <- utils::read.delim(tsv, stringsAsFactors = FALSE)
  for (i in seq_len(nrow(p))) {
    has <- requireNamespace(p$Package[i], quietly = TRUE)
    cat(sprintf("%-12s %-6s %s\n", p$Package[i],
                ifelse(has, "ok", "MISS"), p$description[i]))
  }
} else {
  cat("table not found, skip\n")
}

cat("\n== suggested install command for missing packages ==\n")
need <- c("ggpubr", "GUniFrac", "FSA", "agricolae", "picante", "file2meco")
miss <- need[!vapply(need, requireNamespace, logical(1), quietly = TRUE)]
if (length(miss) == 0) {
  cat("none\n")
} else {
  cat("install.packages(c(", paste0('"', miss, '"', collapse = ", "), "))\n")
}
