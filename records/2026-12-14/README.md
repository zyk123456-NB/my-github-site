# records/2026-12-14

2026-12-14 的一次 WorkBuddy 会话存档：从「16S rRNA 扩增子测序分析该看哪些文献」的文献梳理，到把 microeco 官方教程本地化、写出 `skills/microeco-amplicon-analysis` 技能，再到在 R 4.6.1 上跑通端到端冒烟测试的全过程。

## 文件

| 文件 | 内容 |
|---|---|
| [`chat-record.md`](chat-record.md) | 会话完整记录：8 轮提问 + 7 轮回答 + 107 次工具调用摘要，开头带提问索引 |
| [`literature-16S.md`](literature-16S.md) | 16S 扩增子分析文献 / 软件文档 / Protocol 清单：最佳实践综述、端到端 Protocol、各环节软件原始文献、参考数据库、下游统计、基准评测 |
| [`worklog.md`](worklog.md) | 当天工作日志：环境基线、依赖坑、验证结论 |
| [`restore.md`](restore.md) | 换一台电脑时按此恢复环境（装包 → 装技能 → 拉教程 → 冒烟测试 → 跑自己的数据） |
| [`figures/`](figures/) | 冒烟测试代表性输出（microeco 自带 90 样本数据集） |

## 冒烟测试结果

| 项 | 值 |
|---|---|
| 数据 | microeco 自带 `dataset`，90 样本 / 404 features |
| 过滤后 | 403 features（去线粒体、叶绿体） |
| 稀释深度 | 932 |
| 输出 | 7 张图 + 差异分析 / 多样性 / 丰度表 |

## 脱敏说明

- 会话中曾出现一次 GitHub fine-grained PAT，导出时已统一替换为 `<REDACTED-GITHUB-PAT>`，并做过残留校验。
- 记录保留本机路径与账户名（`C:\Users\admin\...`），属于环境信息，不涉及凭据。
- 原始 `.jsonl` 会话文件未上传（含内部会话结构），仅保留可读 Markdown 版。

## 相关

技能本体在仓库根目录 [`skills/microeco-amplicon-analysis/`](../../skills/microeco-amplicon-analysis/)，安装方式见[根 README](../../README.md)。
