# 2026-12-14

## 16S rRNA 扩增子测序分析文献清单
- 用户开始 16S rRNA 基因扩增子测序数据分析工作流，需要文献/软件文档/方法学 Protocol 清单。
- 已交付：按「最佳实践综述 → 端到端 Protocol → 各环节软件与原始文献 → 参考数据库 → 下游统计 → 基准评测」组织的推荐清单。
- 推荐主线：QIIME 2 + DADA2（ASV）+ SILVA 138.1 + phyloseq/microeco + ANCOM-BC2；并列对照 mothur MiSeq SOP、USEARCH/UNOISE3。
- 若后续做具体分析，优先复用 QIIME 2 gut-to-soil 教程与 Curr Protoc Bioinformatics 2020 在线版。

## microeco 教程本地化 + 个人技能建设
- 克隆官方教程 https://github.com/ChiLiubio/microeco_tutorial 到 C:/Users/admin/.workbuddy/references/microeco_tutorial（稳定路径），项目内 reference/microeco_tutorial 为 junction。
- 新建用户级技能 C:/Users/admin/.workbuddy/skills/microeco-amplicon-analysis（SKILL.md + 4 个 references + check_env.R + run_workflow.R），已通过 quick_validate 并打包到 dist/microeco-amplicon-analysis.zip。
- 环境：R 4.6.1，用户库 C:/Users/admin/AppData/Local/R/win-library/4.6，已装 microeco 2.5.0、file2meco、ggpubr、GUniFrac、FSA、agricolae、picante、seqinr、rcompanion、pdftools。
- 已知依赖坑：KW_dunn→FSA；plot_diff_abund 字母→rcompanion；save_table 存代表序列→seqinr；file2meco→rhdf5(Bioconductor)。
- 冒烟测试通过：data(dataset) 90 样本/404 feature/稀释至 932，输出在 reference/smoke_test。
- 用户 GitHub：用户名 zyk123456-NB，仓库 my-github-site。
- 2026-12-14 16:41 已用用户提供的一次性 fine-grained PAT 推送成功：6f9af21..3a0a826 → main，远端新增 .gitattributes、README.md（重写）、skills/（技能源码 + zip），index.html 未改动。推送后用 ls-remote/fetch 复核通过；origin 远程地址未被写令牌，本地无令牌残留。**提醒用户撤销该 PAT（已在对话中暴露）。**
- 经验：向显式 URL 推送后本地 origin/* 跟踪引用不会自动更新，需 git fetch 再核对，否则会误判"没推上去"。
