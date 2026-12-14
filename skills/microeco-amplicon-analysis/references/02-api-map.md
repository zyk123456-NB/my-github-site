# 已验证的 API 地图

本文件只收录**在官方教程 Rmd 原文中出现过**的调用形式。列名、参数若未在此列出，先 `?类名` 或 `grep` 确认，禁止凭印象补写。

## microtable（基础类，`02-basic_class.Rmd`）

```r
# 建库：至少给 otu_table；sample_table 的 rownames 必须是样本名
mt <- microtable$new(sample_table = sample_info, otu_table = otu_table,
                     tax_table = tax_table, phylo_tree = phylo_tree)
mt <- microtable$new(otu_table = otu_table)                    # 自动生成样本表
mt <- microtable$new(sample_table = x, otu_table = y, auto_tidy = FALSE)
```

| 方法/函数 | 文档中的调用 | 说明 |
|---|---|---|
| `tidy_taxonomy()` | `taxonomy_table %<>% tidy_taxonomy` | 统一 `p__`/`g__` 前缀、清理 NA/unknown，**必须在基于分类的丰度与差异分析前执行** |
| `$filter_pollution()` | `mt$filter_pollution(taxa = c("mitochondria", "chloroplast"))` | 去污染类群 |
| `$tidy_dataset()` | `mt$tidy_dataset()` | 对齐 otu/tax/sample/tree，手动改表后必须调用 |
| `$filter_taxa()` | `mt$filter_taxa(rel_abund = 0.0001, freq = 0.1)` | 按相对丰度与出现频率过滤 feature |
| `$cal_abund()` | `mt$cal_abund()`；`mt$cal_abund(select_cols = "ASV")`；`mt$cal_abund(rel = FALSE)` | 结果存入 `mt$taxa_abund`（按分类级列表） |
| `$save_abund()` | `mt$save_abund(dirpath = "taxa_abund")`；`merge_all = TRUE, sep = "\t", rm_un = TRUE` | 导出丰度表 |
| `$rarefy_samples()` | `mt$rarefy_samples(sample.size = 10000)` | 稀释；`method = "SRS"` 为另一种算法；2.5.0 起 `replace` 默认 FALSE |
| `$cal_alphadiv()` | `mt$cal_alphadiv(PD = FALSE)` | 结果存入 `mt$alpha_diversity` |
| `$cal_betadiv()` | `mt$cal_betadiv(unifrac = FALSE)` | 默认 Bray、Jaccard、UniFrac；UniFrac 需 GUniFrac |
| `$save_alphadiv()` / `$save_betadiv()` | `dirpath = "alpha_diversity"` | 导出 |
| `$sample_sums()` / `$taxa_sums()` | `mt$sample_sums() %>% range` | 检查测序深度 |
| `$sample_names()` / `$taxa_names()` | 同上 | 取名字 |
| `$merge_taxa()` | `mt$merge_taxa("Genus")` | 按分类级合并特征，返回新 microtable |
| `$merge_samples()` | `mt$merge_samples("Group")` | 按分组合并样本 |
| `$add_rownames2tax()` | `mt$add_rownames2tax("ASV")` | 把 feature 名作为 tax_table 末列 |
| `$rename_taxa()` | `mt$rename_taxa(newname_prefix = "new_name_")` | 重命名特征 |
| `$save_table()` | `mt$save_table(dirpath = "basic_files", sep = ",")` | 导出全部基础数据 |
| `clone()` | `mt2 <- clone(mt)` | **唯一正确的备份方式** |

子集操作没有专用函数：直接改 `$sample_table` / `$tax_table` / `$otu_table`，随后 `$tidy_dataset()`。

```r
g1 <- clone(mt); g1$sample_table <- subset(g1$sample_table, Group == "CW"); g1$tidy_dataset()
p1 <- clone(mt); p1$tax_table <- subset(p1$tax_table, Phylum == "p__Proteobacteria"); p1$tidy_dataset()
```

## trans_norm（归一化，`02-basic_class.Rmd`）

```r
tmp <- trans_norm$new(dataset = mt)
mt_rare <- tmp$norm(method = "rarefy", sample.size = 10000)
mt_clr  <- tmp$norm(method = "clr")
```

`method` 可用值（教程原文列举）：`rarefy`、`clr`、`rclr`、`TSS`、`GMPR`、`CSS`、`TMM`、`RLE`、`DESeq2`(median ratio)、`log10`、`sqrt`。

## trans_abund（组成可视化，`03-Composition-based_class.Rmd`）

```r
t1 <- trans_abund$new(dataset = mt, taxrank = "Phylum", ntaxa = 10, groupmean = "Group")
t1 <- trans_abund$new(dataset = mt, taxrank = "Genus", ntaxa = 20, show = 0,
                      high_level = "Phylum", delete_taxonomy_prefix = FALSE)
```

绘图方法：`plot_bar()`（支持 `others_color`、`facet`、`bar_full`、`use_alluvium`、`ggnested`）、`plot_heatmap()`、`plot_box()`、`plot_pie()`、`plot_donut()`、`plot_radar()`、`plot_line()`、`plot_tern()`。
默认会过滤未分类类群（`p__`、`g__`）。

## trans_venn（`03-`）

```r
t1 <- trans_venn$new(tmp, ratio = NULL); t1$plot_venn()
```

## trans_alpha（α 多样性，`04-Diversity-based_class.Rmd`）

```r
t1 <- trans_alpha$new(dataset = mt_rarefied, group = "Group")
t1 <- trans_alpha$new(dataset = mt_rarefied, group = "Type", by_group = "Group")
t1$cal_diff(method = "KW")
t1$cal_diff(method = "KW_dunn", measure = "Chao1", KW_dunn_letter = TRUE)
t1$cal_diff(method = "anova")
t1$plot_alpha(plot_type = "ggboxplot", measure = "Shannon")
```

`cal_diff` 的 `method` 见原文：`KW`、`KW_dunn`、`wilcox`、`t.test`、`anova`（还可加 `formula`，如 `formula = "Group + Type"`）。
实测 `trans_alpha` 的 `res_diff` 列：`Comparison, Measure, Method, Group, P.unadj, P.adj, Significance`（`Significance` 为 `ns`/`*` 等符号）。
`plot_alpha` 的 `plot_type`：`ggboxplot`、`ggdotplot`、`ggviolin`、`ggstripchart`、`ggerrorplot`、`errorbar`、`barerrorbar`（默认行为随版本变化，v1.9.0 起由 `plot_type` 控制）。
`KW_dunn` 需要 FSA；`anova` 多重比较需要 agricolae；`PD = TRUE` 需要 picante。

## trans_beta（β 多样性，`04-`）

```r
t1 <- trans_beta$new(dataset = mt_rarefied, group = "Group", measure = "bray")
t1$cal_ordination(method = "PCoA", ncomp = 5)   # 亦有 "PCA"、"DCA"，无参时用默认
t1$plot_ordination(plot_color = "Group", plot_shape = "Group",
                   plot_type = c("point", "ellipse", "centroid"))
t1$cal_manova(manova_all = FALSE, group = "Group", by_group = "Type")
t1$cal_anosim(group = "Group")
t1$cal_group_distance(within_group = TRUE)
t1$cal_group_distance_diff(method = "wilcox")
t1$plot_group_distance()
```

结果分别在 `$res_ordination`、`$res_manova`、`$res_anosim`、`$res_group_distance` 等字段（用前先 `names(t1)` 确认）。

## trans_rarefy（稀释曲线，`04-`、`12-mecodev.Rmd`）

```r
t1 <- trans_rarefy$new(dataset = mt, ...); t1$plot_rarefy()
```

## trans_diff（差异丰度，`05-Model-based_class.Rmd`）

**实测列名（microeco 2.5.0，本机跑通）**：
- `method = "lefse"` → `res_diff` 列为 `Comparison, Taxa, Method, Group, LDA, P.unadj, P.adj, Significance`
- `method = "KW_dunn"` → `res_diff` 列为 `Taxa, Method, Group, Letter, MonoLetter, Significance`

```r
t1 <- trans_diff$new(dataset = mt, method = "lefse", group = "Group", alpha = 0.01, lefse_subgroup = NULL)
t1 <- trans_diff$new(dataset = mt, method = "KW", group = "Group", taxa_level = "all", filter_thres = 0.001)
t1 <- trans_diff$new(dataset = mt, method = "KW_dunn", group = "Group", taxa_level = "Genus", filter_thres = 0.0001)
t1 <- trans_diff$new(dataset = mt, method = "anova", formula = "Group + Type", taxa_level = "Phylum",
                     filter_thres = 0.001, transformation = "AST")
t1 <- trans_diff$new(dataset = mt, method = "ancombc2", group = "Group", taxa_level = "OTU", filter_thres = 0.01)
t1 <- trans_diff$new(dataset = mt, method = "linda", group = "Group", taxa_level = "OTU", filter_thres = 0.001)
t1 <- trans_diff$new(dataset = mt, method = "rf", group = "Group", taxa_level = "Genus")
```

支持的方法（原文列举）：KW、wilcox、KW_dunn、t 检验、ANOVA、Scheirer Ray Hare、线性回归、metastat、LEfSe、RF、metagenomeSeq、DESeq2、ALDEx2（`ALDEx2_t` / `ALDEx2_kw`）、ANCOM-BC2、LinDA、beta 回归、LME/GLMM（`lme`、`glmm`）。
结果在 `$res_diff`；绘图 `plot_diff_bar(threshold = 4, use_number = 1:30)`、`plot_diff_abund(plot_type = "barerrorbar")`、`plot_diff_cladogram()`、`plot_volcano()`。
对 ASV/OTU 用 `otu_table` 路线，对属及以上用 `taxa_abund` 路线（`taxa_level`）。

## trans_network（`05-`）

```r
t1 <- trans_network$new(dataset = mt, cor_method = "pearson", filter_thres = 0.001)
t1$cal_network(COR_p_thres = 0.05, COR_cut = 0.6)
t1$cal_module(); t1$cal_network_attr(); t1$get_node_table(); t1$get_edge_table()
t1$cal_sum_links(); t1$save_network()
t1$plot_network(); t1$plot_taxa_roles(use_type = 1)
t1$plot_sum_links(method = "circlize", transparency = 0.2)
```

## trans_nullmodel（`05-`）

`cal_ses_betamntd()`、`cal_ses_betampd()`、`cal_rcbray()`、`cal_NST()`、`cal_NST_test()`，结果见教程对应小节与 `Files/cal_rcbray.csv`、`Files/cal_ses_betamntd.csv`。

## trans_classifier（`05-`）

```r
t1 <- trans_classifier$new(dataset = mt, y.response = "Saline", x.predictors = "Genus")
t1$cal_split(prop.train = 3/4); t1$cal_feature_sel(boruta.maxRuns = 300, boruta.pValue = 0.01)
t1$set_trainControl(); t1$cal_train(); t1$cal_predict(); t1$cal_ROC()
t1$plot_ROC(); t1$plot_feature_imp()
t1$cal_caretList(methodList = c("rf", "svmRadial")); t1$cal_caretList_resamples()
```

## trans_env（环境因子，`06-Explainable_class.Rmd`）

```r
t1 <- trans_env$new(dataset = mt, add_data = env_data[, 4:11])
t1$cal_diff(group = "Group", method = "KW_dunn"); t1$plot_diff(measure = "pH", add_sig = TRUE)
t1$cal_ordination(method = "dbRDA", use_measure = "bray")
t1$trans_ordination(adjust_arrow_length = TRUE, max_perc_env = 1.5)
t1$cal_ordination_anova(); t1$cal_ordination_envfit()
t1$plot_ordination(plot_color = "Group")
t1$cal_cor(use_data = "Genus"); t1$plot_cor()
t1$cal_mantel(...)  # 见 06 章 Mantel 小节
```

## trans_func（功能预测，`06-`）

```r
t2 <- trans_func$new(mt); t2$cal_func(prok_database = "FAPROTAX")
t2$cal_func_FR(abundance_weighted = FALSE, perc = FALSE, adj_tax = FALSE)
t2$cal_func_FR_comm(); t2$plot_func_FR()
t1$cal_tax4fun2(blast_tool_path = "...", path_to_reference_data = "Tax4Fun2_ReferenceData_v2", ...)
```

结果表在 `$res_func`，可再喂给 `trans_diff`（教程有 "FAPROTAX + differential test" 示例，见 `14-Other_examples.Rmd`）。

## file2meco（上游导入，`08-file2meco.Rmd`）

```r
library(file2meco)
mt <- qiime2meco(abund_file_path, sample_table = sample_file_path,
                 taxonomy_table = taxonomy_file_path, phylo_tree = tree_data,
                 rep_fasta = rep_data, auto_tidy = TRUE)
mt <- phyloseq2meco(physeq)        # 反向：meco2phyloseq(mt)
mt <- humann2meco(abund_file_path, db = "MetaCyc")
```

QIIME 2 需要导出的文件：feature table（`*_table.qza` 转出的 tsv/csv 或 `--to-hdf5` 后读取）、taxonomy、tree、rep-seqs。字段名以 `?qiime2meco` 为准。
