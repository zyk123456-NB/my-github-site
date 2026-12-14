#!/usr/bin/env Rscript
# microeco 扩增子分析分阶段执行器。
# 用法：
#   Rscript run_workflow.R --stage all --outdir results --group Group
#   Rscript run_workflow.R --stage explore --otu otu.csv --sample meta.csv --tax tax.csv --group Treatment
# 参数：
#   --stage   preprocess | explore | test | all   (默认 all)
#   --otu     特征表 csv，行=feature 列=样本（缺省则用 microeco 自带示例数据）
#   --sample  样本信息表 csv，行名=样本名
#   --tax     分类表 csv，行名与 --otu 一致
#   --tree    可选，nwk 树文件
#   --group   分组列名（默认 Group）
#   --depth   稀释深度（默认 = 最小样本深度）
#   --outdir  输出目录（默认 results）
# 只使用官方教程中出现过的调用；每个阶段打印检查项，结果写入 outdir。

suppressPackageStartupMessages({
  library(microeco)
  library(ggplot2)
})

args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(key, default = NULL) {
  i <- match(paste0("--", key), args)
  if (is.na(i) || i == length(args)) return(default)
  args[i + 1]
}

stage   <- get_arg("stage", "all")
outdir  <- get_arg("outdir", "results")
group   <- get_arg("group", "Group")
otu_f   <- get_arg("otu")
sample_f<- get_arg("sample")
tax_f   <- get_arg("tax")
tree_f  <- get_arg("tree")
depth   <- suppressWarnings(as.numeric(get_arg("depth", NA)))

dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
set.seed(123)
theme_set(theme_bw())

say <- function(...) cat(sprintf(...), "\n")
save_fig <- function(p, name, w = 8, h = 5) {
  f <- file.path(outdir, paste0(name, ".pdf"))
  ggplot2::ggsave(f, p, width = w, height = h)
  say("  figure -> %s", f)
}
# 可选依赖缺失时不让整条流程中断
safe <- function(expr, label) {
  tryCatch(expr, error = function(e) {
    say("[skip] %s failed: %s", label, conditionMessage(e))
    NULL
  })
}

# ---------- 建库 ----------
build_object <- function() {
  if (is.null(otu_f)) {
    say("[data] 使用 microeco 自带示例数据 data(dataset)")
    data(dataset, package = "microeco", envir = environment())
    return(get("dataset", envir = environment()))
  }
  say("[data] 读取用户文件")
  otu <- read.csv(otu_f, row.names = 1, check.names = FALSE)
  tax <- if (!is.null(tax_f)) read.csv(tax_f, row.names = 1, check.names = FALSE) else NULL
  smp <- if (!is.null(sample_f)) read.csv(sample_f, row.names = 1, check.names = FALSE) else NULL

  if (!is.null(tax)) {
    tax <- tidy_taxonomy(tax)          # 统一 p__/g__ 前缀，需在分类相关分析前完成
    say("[data] tidy_taxonomy 完成")
  }
  tree <- if (!is.null(tree_f)) ape::read.tree(tree_f) else NULL

  mt <- microtable$new(sample_table = smp, otu_table = otu, tax_table = tax, phylo_tree = tree)
  mt
}

mt <- build_object()
say("[check] samples=%d features=%d", length(mt$sample_names()), length(mt$taxa_names()))
if (!is.null(mt$sample_table) && group %in% colnames(mt$sample_table)) {
  say("[check] group '%s' levels: %s", group,
      paste(unique(as.character(mt$sample_table[[group]])), collapse = ", "))
} else {
  say("[warn] 分组列 '%s' 不在 sample_table 中，后续检验会跳过", group)
}

prep <- function(mt) {
  mt$filter_pollution(taxa = c("mitochondria", "chloroplast"))
  mt$tidy_dataset()
  mt$filter_taxa(rel_abund = 0.0001, freq = 0.1)
  mt$tidy_dataset()
  mt
}

do_preprocess <- function(mt) {
  say("\n== stage: preprocess ==")
  mt <- prep(mt)
  say("[check] after filter: samples=%d features=%d", length(mt$sample_names()), length(mt$taxa_names()))
  say("[check] library size range: %s", paste(round(range(mt$sample_sums()), 1), collapse = " - "))

  mt$cal_abund()
  mt$save_abund(dirpath = file.path(outdir, "taxa_abund"))
  safe(mt$save_table(dirpath = file.path(outdir, "basic_files"), sep = ","), "save_table")

  d <- if (is.na(depth)) min(mt$sample_sums()) else depth
  say("[norm] rarefaction depth = %s (min library size = %s)", d, round(min(mt$sample_sums())))
  mt_r <- clone(mt)
  mt_r$rarefy_samples(sample.size = d)
  say("[check] rarefied range: %s", paste(round(range(mt_r$sample_sums()), 1), collapse = " - "))
  saveRDS(list(depth = d), file.path(outdir, "params.rds"))
  mt_r
}

do_explore <- function(mt) {
  say("\n== stage: explore ==")
  mt_r <- do_preprocess(mt)

  t1 <- trans_abund$new(dataset = mt_r, taxrank = "Phylum", ntaxa = 10, groupmean = group)
  save_fig(t1$plot_bar(others_color = "grey70", legend_text_italic = FALSE),
           "bar_phylum", 9, 5)

  t2 <- trans_abund$new(dataset = mt_r, taxrank = "Genus", ntaxa = 30, show = 0)
  save_fig(t2$plot_heatmap(), "heatmap_genus", 10, 6)

  mt_r$cal_alphadiv(PD = FALSE)
  say("[check] alpha_diversity columns: %s",
      paste(colnames(mt_r$alpha_diversity), collapse = ", "))
  mt_r$save_alphadiv(dirpath = file.path(outdir, "alpha_diversity"))

  a1 <- trans_alpha$new(dataset = mt_r, group = group)
  a1$cal_diff(method = "KW")
  say("[alpha] res_diff columns: %s", paste(colnames(a1$res_diff), collapse = ", "))
  write.csv(a1$res_diff, file.path(outdir, "alpha_diff_KW.csv"), row.names = FALSE)
  save_fig(a1$plot_alpha(plot_type = "ggboxplot", measure = "Shannon", add = "jitter"),
           "alpha_shannon", 6, 5)

  mt_r$cal_betadiv(unifrac = FALSE)
  say("[check] beta_diversity metrics: %s", paste(names(mt_r$beta_diversity), collapse = ", "))
  mt_r$save_betadiv(dirpath = file.path(outdir, "beta_diversity"))

  b1 <- trans_beta$new(dataset = mt_r, group = group, measure = "bray")
  b1$cal_ordination(method = "PCoA", ncomp = 5)
  save_fig(b1$plot_ordination(plot_color = group, plot_type = c("point", "ellipse")),
           "pcoa_bray", 6, 5)

  b1$cal_anosim(group = group)
  say("[beta] ANOSIM:"); print(b1$res_anosim)
  b1$cal_manova(manova_all = TRUE, group = group)
  say("[beta] PERMANOVA:"); print(b1$res_manova)

  b1$cal_group_distance(within_group = TRUE)
  save_fig(b1$plot_group_distance(), "group_distance", 6, 5)

  saveRDS(list(depth = if (file.exists(file.path(outdir, "params.rds")))
    readRDS(file.path(outdir, "params.rds"))$depth else NA),
    file.path(outdir, "params.rds"))
  mt_r
}

do_test <- function(mt) {
  say("\n== stage: test ==")
  mt_r <- do_preprocess(mt)

  d1 <- trans_diff$new(dataset = mt_r, method = "lefse", group = group, alpha = 0.05)
  say("[diff] res_diff columns: %s", paste(colnames(d1$res_diff), collapse = ", "))
  write.csv(d1$res_diff, file.path(outdir, "diff_lefse.csv"), row.names = FALSE)
  save_fig(d1$plot_diff_bar(use_number = 1:20), "diff_lefse_bar", 8, 6)

  d2 <- trans_diff$new(dataset = mt_r, method = "KW_dunn", group = group,
                       taxa_level = "Genus", filter_thres = 0.0001)
  write.csv(d2$res_diff, file.path(outdir, "diff_kw_dunn_genus.csv"), row.names = FALSE)
  save_fig(d2$plot_diff_abund(use_number = 1:20, plot_type = "barerrorbar"),
           "diff_kw_dunn_abund", 9, 7)

  say("[diff] 两种方法结果分别写入 diff_lefse.csv / diff_kw_dunn_genus.csv，比较交集后再下结论")
  NULL
}

if (stage %in% c("preprocess", "explore", "all")) {
  if (stage == "preprocess") {
    invisible(do_preprocess(mt))
  } else if (stage == "explore") {
    invisible(do_explore(mt))
  } else {
    invisible(do_explore(mt))
    invisible(do_test(mt))
  }
} else if (stage == "test") {
  invisible(do_test(mt))
} else {
  stop("unknown --stage: ", stage)
}

writeLines(capture.output(sessionInfo()), file.path(outdir, "sessionInfo.txt"))
say("\n[done] outputs in %s", normalizePath(outdir, winslash = "/", mustWork = FALSE))
