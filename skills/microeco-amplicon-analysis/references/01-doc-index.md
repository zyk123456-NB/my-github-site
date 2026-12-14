# 文档索引与检索方法

本地克隆：`C:/Users/admin/.workbuddy/references/microeco_tutorial/`
来源仓库：https://github.com/ChiLiubio/microeco_tutorial （官方 bookdown 教程源码）
在线渲染版：https://chiliubio.github.io/microeco_tutorial/

克隆是 `--depth 1` 的浅克隆，如需更新：`git -C <路径> pull` 或删除后重新 clone。

## 章节 → 类 → 用途

| 文件 | 包含的类/内容 | 用于 |
|---|---|---|
| `01-intro.Rmd` | Framework、R6 Class、Help、RTools、Dependence、Plot、RStudio、Citation | 安装与依赖、理解 R6 对象、引用格式 |
| `02-basic_class.Rmd` | `microtable`、`trans_norm` | 建库、过滤、稀释、丰度表、α/β 距离、归一化 |
| `03-Composition-based_class.Rmd` | `trans_abund`、`trans_venn` | 门/属水平组成图、堆积柱、热图、饼/环、Venn |
| `04-Diversity-based_class.Rmd` | `trans_alpha`、`trans_beta`、`trans_rarefy` | α 多样性检验与绘图、β 排序（PCoA/NMDS/DCA/PCA）、MANOVA/ANOSIM、组内距离、稀释曲线 |
| `05-Model-based_class.Rmd` | `trans_diff`、`trans_network`、`trans_nullmodel`、`trans_classifier` | 差异丰度、共现网络、零模型、机器学习分类 |
| `06-Explainable_class.Rmd` | `trans_env`、`trans_func`、`trans_metab` | 环境因子（RDA/dbRDA、Mantel、相关）、功能预测（FAPROTAX/Tax4Fun2）、代谢物 |
| `07-1.Niche_visualization.Rmd` | 生态位可视化 | 生态位宽度/重叠展示 |
| `07-2.Multiomics_MST.Rmd` | `trans_multiomics`、`trans_mst` | 多组学整合、MST 网络 |
| `08-file2meco.Rmd` | `qiime2meco()`、`phyloseq2meco()`、`humann2meco()`、`metaphlan2meco()`、`kraken2meco()`、PICRUSt2 等 | **把上游工具输出导入 microtable**，接 QIIME 2 必看 |
| `09-Otherdata.Rmd` | 真菌（ITS）、宏基因组、肠道数据示例 | 非 16S 数据与特殊数据结构 |
| `10-Notes.Rmd` | Github Issues、分组顺序、叠加图层、多组配色、`clone`/`save` 用法、自定义数据输入 | 踩坑速查 |
| `11-meconetcomp.Rmd` | `meconetcomp` 配套包 | 多网络比较（模块、拓扑属性、边比较） |
| `12-mecodev.Rmd` | `trans_rarefy`、`trans_ts`、`trans_gamma` | 稀释程度、时间序列、γ 多样性 |
| `13-mecoturn.Rmd` | `betaturn`、`taxaturn` | 群落时间/空间周转 |
| `14-Other_examples.Rmd` | 自定义柱状图顺序、`tidy_taxonomy`、未知类群、Mantel+相关热图、PCoA+箱线图、FAPROTAX+差异检验、RDA 输出、betaNRI/betaNTI | 典型疑难场景的官方答案 |
| `15-Pipeline.Rmd` | 管道（`$` 链式）写法汇总 | 把多步操作串成一条链 |
| `prerequisite_packages.tsv` | 函数 ↔ 所需可选包对照表 | 判断某方法缺哪个包 |
| `Files/*.csv` | 教程结果表样例（`res_lefse.csv` 等） | 对照输出列名与数值 |

渲染后的 HTML 在 `docs/` 下（`basic-class.html`、`composition-based-class.html`、`diversity-based-class.html`、`explainable-class.html`、`file2meco-package.html` 等），可离线用浏览器打开。
示例图片在 `Images/` 下，文件名与教程图注对应。

## 检索配方

按函数名找用例：

```bash
grep -rn 'filter_taxa(' C:/Users/admin/.workbuddy/references/microeco_tutorial/*.Rmd
```

按类找全部调用形式：

```bash
grep -rhoE 'trans_diff\$new\([^)]*\)' C:/Users/admin/.workbuddy/references/microeco_tutorial/*.Rmd | sort -u
```

找某方法支持的 `method` 取值（差异检验、排序、归一化）：

```bash
grep -rhoE 'method = "[A-Za-z0-9_.]+"' C:/Users/admin/.workbuddy/references/microeco_tutorial/05-Model-based_class.Rmd | sort -u
```

确认某参数是否真实存在：

```bash
grep -rn 'KW_dunn_letter' C:/Users/admin/.workbuddy/references/microeco_tutorial/
```

R 内帮助（最终权威，含完整参数说明）：

```r
?microtable; ?trans_diff; ?trans_alpha; ?trans_beta; ?trans_abund; ?trans_env; ?trans_func; ?trans_norm
```
