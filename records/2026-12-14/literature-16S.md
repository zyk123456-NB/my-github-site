# 16S rRNA 扩增子测序：文献 / 软件文档 / Protocol 清单

> 由 2026-12-14 会话导出，原文未改动。

下面按对 16S 扩增子分析流程的实际作用分层整理。**先说结论**：目前引用最稳、文档最全的主线是 **QIIME 2 + DADA2（ASV）+ SILVA 138.1 + phyloseq/microeco + ANCOM-BC2**；mothur 的 MiSeq SOP 和 USEARCH/UNOISE3 作为并列路线，写方法部分时经常需要交代“为什么不用另一条”。

---

## 一、总体方法学与最佳实践（必读，放在引言和方法学辩护里）

- **Knight et al. 2018, *Nature Reviews Microbiology* 16:410–422** “Best practices for analysing microbiomes”（DOI 10.1038/s41579-018-0029-9）。实验设计、技术变异、分析决策的标准引文。
- **Callahan, McMurdie & Holmes 2017, *ISME J* 11:2639–2643** “Exact sequence variants should replace OTUs…”（10.1038/ismej.2017.119）。说明采用 ASV 而非 OTU 的立论依据。
- **McMurdie & Holmes 2014, *PLoS Comput Biol* 10:e1003531** “Waste not, want not: why rarefying…”（10.1371/journal.pcbi.1003531）。稀释（rarefaction）争议的原始出处，审稿人常问。
- **Gloor et al. 2017, *Front Microbiol* 8:2224** “Microbiome datasets are compositional: and this is not optional”（10.3389/fmicb.2017.02224）。相对丰度必须先做组成型数据分析（CLR 等），差异分析方法的理论支撑。

## 二、端到端 Protocol（照下面流程分步操作）

- **QIIME 2 官方 Gut-to-Soil 教程**（docs.qiime2.org，随版本更新，2026 版仍是最完整的实操主线）：导入 → cutadapt 去引物 → DADA2 去噪 → 分类器注释 → 多样性 → ANCOM-BC2。
- **Estaki et al. 2020, *Current Protocols in Bioinformatics* 70:e100** “QIIME 2 Enables Comprehensive End-to-End Analysis…”；配套**在线实时更新版** curr-protoc-bioinformatics.qiime2.org（比静态 PDF 更值得跟）。
- **mothur MiSeq SOP**（mothur.org/wiki/miseq_sop）：Schloss 实验室标准操作流程，配套引用 **Kozich et al. 2013, *AEM* 79:5112–5120**。做 OTU/传统路线或用 MiSeq 双端数据时几乎必看。
- **Yang et al. 2025, *Bio-101* e1011032** “Using QIIME 2 2025.4 to Analyze Microbiome 16S rDNA and ITS Amplicon Sequencing Data”（10.21769/BioProtoc.1011032）。中文团队撰写、按最新版本逐步操作，适合快速上手。
- **Bars-Cortina et al. 2023, *Current Protocols* 3:e930**（10.1002/cpz1.930）。专攻**属、种水平注释**：DADA2 + SILVA 138.1 + 自定义 BLAST + NCBI RefSeq Targeted Loci 三法交叉定种，种水平准确率提升明显。
- **Chong et al. 2020, *Nature Protocols* 15:799–821** “Using MicrobiomeAnalyst…”（10.1038/s41596-019-0264-1）。无编程基础也能做完整统计与出图，适合作为标准化、可复现的补充分析。
- **Liu et al. 2025, *Nature Protocols*** “A workflow for statistical analysis and visualization of microbiome omics data using the R microeco package”（10.1038/s41596-025-01239-4）。最新、最系统的 R 端统计与可视化工作流（含差异分析、机器学习、网络）。
- **Curry et al. 2024, *Current Protocols*** “Microbial Community Profiling Protocol with Full-length 16S rRNA Sequences and Emu”。若走 PacBio/ONT 全长 16S，用这篇。

## 三、主流软件官方文档 + 原始文献（方法部分必须各引一篇）

| 环节 | 文档 | 原始文献 |
|---|---|---|
| 全流程平台 | docs.qiime2.org（另见 forum.qiime2.org） | Bolyen et al. 2019, *Nat Biotechnol* 37:852–857（10.1038/s41587-019-0209-9） |
| 去噪/ASV | benjjneb.github.io/dada2（4 篇分步教程质量极高） | Callahan et al. 2016, *Nat Methods* 13:581–583（10.1038/nmeth.3869） |
| 去噪/ASV（备选） | github.com/torognes/vsearch；drive5.com/usearch | Edgar 2013 UPARSE, *Nat Methods* 10:996–998；Edgar 2016 UNOISE2（bioRxiv 081257）；Rognes et al. 2016, *PeerJ* 4:e2584 |
| 传统流程/mothur | mothur.org/wiki（manual + SOP + forum） | Schloss et al. 2009, *AEM* 75:7537–7541；Schloss 2020 “Reintroducing mothur: 10 Years Later”, *AEM* 86:e02343-19 |
| 去引物/质控 | cutadapt.readthedocs.io；github.com/OpenGene/fastp | Martin 2011, *EMBnet.journal* 17:10–12；Chen et al. 2018, *Bioinformatics* 34:884–890 |
| 物种注释分类器 | QIIME 2 q2-feature-classifier 文档 | Bokulich et al. 2018, *Microbiome* 6:90（10.1186/s40168-018-0470-z） |

## 四、参考数据库（版本必须写进方法）

- **SILVA 138.1**（arb-silva.de）：Quast et al. 2013, *Nucleic Acids Res* 41:D590–D596。目前 16S 注释最通用的默认选择。
- **Greengenes2**（greengenes2.qiime2.org）：McDonald et al., *Nat Biotechnol* 2023。统一参考树，便于跨研究比较。
- **GTDB**（gtdb.ecogenomic.org）：基因组水平分类体系，属名规范性强。
- **RDP**、**NCBI RefSeq Targeted Loci**：前者适合朴素贝叶斯训练集，后者是种水平复核的关键库（见上文 Bars-Cortina 2023）。

## 五、下游统计与可视化

- **phyloseq**：McMurdie & Holmes 2013, *PLoS ONE* 8:e61217；joey711.github.io/phyloseq。
- **microeco**（R）：见上文 Nature Protocols 2025，含 trans_diff、trans_network 等模块。
- **ANCOM-BC2**：Lin & Peddada 2024, *Nat Methods* 21:83–91（10.1038/s41592-023-02092-7）——目前差异丰度分析首选的组成型方法。
- **MaAsLin2**：Mallick et al. 2021, *Microbiome* 9:179（10.1186/s40168-021-01101-1），适合多协变量混合模型。
- **LEfSe**：Segata et al. 2011, *Genome Biology* 12:R60（经典，但结果需谨慎解读）。
- **PICRUSt2**：Douglas et al. 2020, *Nat Biotechnol* 38:685–688（10.1038/s41587-020-0548-6），功能预测；注意它只是预测，不能替代宏基因组。

## 六、怎么选、怎么写（值得优先读的 3 篇评测）

- **Prodan et al. 2020, *PLoS ONE* 15:e0227434**：DADA2、QIIME2-Deblur、USEARCH-UNOISE3 在同一批 mock + 粪便样本上的系统对比——DADA2 灵敏度最高但特异性偏低，UNOISE3 平衡最好。选路线的核心依据。
- **Nearing et al. 2018, *PeerJ* 6:e5364** “Denoising the Denoisers”：去噪算法独立评测。
- **Odom et al. 2023, *Scientific Reports* 13:13957**：136 个 mock 样本评测多套流程与库，指出常规工具在属/种水平注释上的局限（可考虑 Kraken2/PathoScope 类方案）。
- 另可参考 **Marizzoni et al. 2020, *Front Microbiol* 11:1262**（流程与操作系统比较）。

---

**实操建议**：先跟着 QIIME 2 的 gut-to-soil 教程完整跑通一遍（它自带 V4 数据与全部输出），再把自己的数据替换进去；跑完后用 mothur MiSeq SOP 或 UNOISE3 做一次平行分析作敏感性检验。方法学部分至少要交代：引物与高变区、测序平台与读长、质控与截断参数、是否合并（pooling）、嵌合体去除方式、参考库版本与日期、稀释深度或 CLR 变换、差异检验方法与多重校正。每个环节都记录软件版本号和完整参数——这套流程最大的可复现性风险就来自这些细节没有被记录下来。

需要我把这份清单整理成可直接导入 Zotero/EndNote 的 BibTeX 或 Excel 文献表，或者针对你手头数据的具体测序平台和高变区定制一份实际执行方案吗？
