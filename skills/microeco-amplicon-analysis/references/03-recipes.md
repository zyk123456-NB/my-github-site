# 分阶段可执行配方

所有调用均取自本地教程原文；参数只写原文出现过的。每段代码后应打印检查项，不要跳过。

## 0. 环境与文档

```r
source("C:/Users/admin/.workbuddy/skills/microeco-amplicon-analysis/scripts/check_env.R")
```

或手动：

```r
packageVersion("microeco")
data(package = "microeco")$results[, "Item"]   # 可用示例数据集
set.seed(123)
library(magrittr); library(ggplot2); theme_set(theme_bw())
```

## 1. 建库

### 1a. 从 QIIME 2 输出（推荐，接上游去噪结果）

```r
library(file2meco)
mt <- qiime2meco(
  abund_file_path    = "feature-table.tsv",       # feature x sample
  sample_table       = "metadata.tsv",
  taxonomy_table     = "taxonomy.tsv",
  auto_tidy          = TRUE
)
```

需要树与代表序列时，另传 `phylo_tree = ape::read.tree("tree.nwk")`、`rep_fasta = "dna-sequences.fasta"`（参数名见 `?qiime2meco`）。

### 1b. 从自己的 csv/tsv

```r
otu  <- read.csv("otu.csv",  row.names = 1, check.names = FALSE)   # 行=feature，列=样本
tax  <- read.csv("tax.csv",  row.names = 1, check.names = FALSE)   # 行名与 otu 一致
meta <- read.csv("meta.csv", row.names = 1, check.names = FALSE)   # 行名=样本名

tax <- tidy_taxonomy(tax)                    # 统一 p__/g__ 前缀，清理 NA/unknown

mt <- microtable$new(sample_table = meta, otu_table = otu, tax_table = tax)
mt
```

检查：`mt$sample_names()` 与 `rownames(meta)` 完全一致；`range(mt$sample_sums())` 记下深度。

## 2. 预处理

```r
mt_raw <- clone(mt)                                  # 备份

mt$filter_pollution(taxa = c("mitochondria", "chloroplast"))
mt$tidy_dataset()
mt$filter_taxa(rel_abund = 0.0001, freq = 0.1)       # 阈值按数据规模调整，必须记录
mt$tidy_dataset()
range(mt$sample_sums())

mt$cal_abund()                                       # -> mt$taxa_abund
mt$save_abund(dirpath = "out/taxa_abund")
mt$save_table(dirpath = "out/basic_files", sep = ",")
```

归一化二选一（写进方法部分）：

```r
# (A) 稀释：用于多样性比较
mt_rare <- clone(mt)
mt_rare$rarefy_samples(sample.size = 10000)          # <= 最小样本深度
range(mt_rare$sample_sums())

# (B) 组成型归一化：用于差异丰度，避免稀释丢信息
tmp <- trans_norm$new(dataset = mt)
mt_clr <- tmp$norm(method = "clr")                   # 亦可 rclr / TSS / CSS / GMPR / TMM
```

## 3. 探索与可视化

```r
# 组成
t1 <- trans_abund$new(dataset = mt, taxrank = "Phylum", ntaxa = 10, groupmean = "Group")
p1 <- t1$plot_bar(others_color = "grey70", legend_text_italic = FALSE)
ggsave("out/bar_phylum.pdf", p1, width = 8, height = 5)

t2 <- trans_abund$new(dataset = mt, taxrank = "Genus", ntaxa = 30, show = 0)
p2 <- t2$plot_heatmap()
ggsave("out/heatmap_genus.pdf", p2, width = 10, height = 6)

# α 多样性
mt_rare$cal_alphadiv(PD = FALSE)                     # -> mt_rare$alpha_diversity
colnames(mt_rare$alpha_diversity)                    # 先看列名，再选 measure
a1 <- trans_alpha$new(dataset = mt_rare, group = "Group")
a1$cal_diff(method = "KW")                           # 两组用 wilcox 或 t.test
print(a1$res_diff)
p3 <- a1$plot_alpha(plot_type = "ggboxplot", measure = "Shannon", add = "jitter")
ggsave("out/alpha_shannon.pdf", p3, width = 6, height = 5)

# β 多样性
mt_rare$cal_betadiv(unifrac = FALSE)                 # -> mt_rare$beta_diversity
b1 <- trans_beta$new(dataset = mt_rare, group = "Group", measure = "bray")
b1$cal_ordination(method = "PCoA", ncomp = 5)
p4 <- b1$plot_ordination(plot_color = "Group", plot_type = c("point", "ellipse"))
ggsave("out/pcoa.pdf", p4, width = 6, height = 5)

b1$cal_anosim(group = "Group");  print(b1$res_anosim)
b1$cal_manova(manova_all = TRUE, group = "Group"); print(b1$res_manova)
```

## 4. 检验与建模

```r
# 差异丰度：至少两种方法交叉验证
d1 <- trans_diff$new(dataset = mt, method = "lefse", group = "Group", alpha = 0.05)
colnames(d1$res_diff)                                # 教程样例列为 Taxa/Method/Group/LDA/P.unadj/P.adj
p5 <- d1$plot_diff_bar(use_number = 1:20); ggsave("out/diff_lefse.pdf", p5, width = 8, height = 6)

d2 <- trans_diff$new(dataset = mt, method = "KW_dunn", group = "Group",
                     taxa_level = "Genus", filter_thres = 0.0001)
p6 <- d2$plot_diff_abund(use_number = 1:20, plot_type = "barerrorbar")
write.csv(d2$res_diff, "out/diff_kw_dunn_genus.csv", row.names = FALSE)

# 环境因子
e1 <- trans_env$new(dataset = mt, add_data = env[, 4:11])
e1$cal_diff(group = "Group", method = "KW_dunn")
e1$cal_ordination(method = "dbRDA", use_measure = "bray")
e1$trans_ordination(adjust_arrow_length = TRUE, max_perc_env = 1.5)
e1$cal_ordination_anova(); print(e1$res_ordination_anova)
p7 <- e1$plot_ordination(plot_color = "Group"); ggsave("out/dbRDA.pdf", p7, width = 7, height = 6)

# 功能预测
f1 <- trans_func$new(mt); f1$cal_func(prok_database = "FAPROTAX")
f1$cal_func_FR(abundance_weighted = FALSE)
write.csv(f1$res_func, "out/faprotax.csv", row.names = FALSE)

# 网络（样本量足够时）
n1 <- trans_network$new(dataset = mt, cor_method = "pearson", filter_thres = 0.001)
n1$cal_network(COR_p_thres = 0.05, COR_cut = 0.6)
n1$cal_module(); n1$cal_network_attr()
print(n1$res_network_attr)
n1$get_node_table(); n1$get_edge_table()
```

## 5. 收尾

```r
writeLines(capture.output(sessionInfo()), "out/sessionInfo.txt")
saveRDS(list(params = params), "out/params.rds")
```

把「读入样本数 / 过滤后 feature 数 / 稀释深度 / 检验方法 / 校正方式」写进 `out/methods.md`。
