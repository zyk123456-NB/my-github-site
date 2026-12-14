# 在新电脑上恢复这套环境

按顺序执行即可，全部命令都是本次会话里**实际跑通过**的，不是理论步骤。

## 0. 前提

- R 4.x（本次验证版本 **R 4.6.1**，Windows）
- 无需 Python 虚拟环境；`tools/export_chat.py` 只是文本转换，用到 Python 3.8+ 标准库

## 1. 安装 R 包

```bash
Rscript -e 'install.packages(c("microeco","file2meco","ggpubr","GUniFrac","FSA","agricolae","picante","seqinr","rcompanion","BiocManager"), repos="https://cloud.r-project.org", Ncpus=4)'
Rscript -e 'BiocManager::install("rhdf5", ask=FALSE, update=FALSE)'
```

> 为什么要这些：`KW_dunn` 需要 **FSA**；差异丰度图显示字母需要 **rcompanion**；`save_table` 存代表序列需要 **seqinr**；`file2meco` 读 QIIME 2 结果需要 **rhdf5**。缺哪个都会在中途报错，一次装齐省事。

验证：

```bash
Rscript -e 'cat(as.character(packageVersion("microeco")), "\n")'
```

## 2. 安装技能

技能是用户级的，装在 `~/.workbuddy/skills/`（Windows 即 `C:\Users\<你>\.workbuddy\skills\`）：

```bash
# 二选一
# A. 从本备份解压
unzip microeco-amplicon-analysis.zip -d ~/.workbuddy/skills/
# B. 直接把 skill/microeco-amplicon-analysis 整个文件夹拷进去
```

装完目录结构应为：

```
~/.workbuddy/skills/microeco-amplicon-analysis/
├── SKILL.md
├── references/{01-doc-index,02-api-map,03-recipes,04-conclusions}.md
└── scripts/{check_env.R,run_workflow.R}
```

自检：

```bash
Rscript ~/.workbuddy/skills/microeco-amplicon-analysis/scripts/check_env.R
```

## 3. 取回官方教程（技能的依据来源）

```bash
mkdir -p ~/.workbuddy/references
git clone --depth 1 https://github.com/ChiLiubio/microeco_tutorial.git \
  ~/.workbuddy/references/microeco_tutorial
```

技能里的所有函数名、参数取值都以这份本地教程为准，**没有它技能也会工作，但遇到不确定的调用就无法自查**，建议装上。

## 4. 冒烟测试（确认环境没问题再上真数据）

```bash
Rscript ~/.workbuddy/skills/microeco-amplicon-analysis/scripts/run_workflow.R \
  --stage all --outdir ~/wb_smoke
```

期望：90 样本 / 404 feature / 过滤后 403 / 稀释深度 932，输出 7 张 PDF 和多张 CSV。可对照 `outputs/smoke_test/` 里的结果。

## 5. 跑自己的数据

```bash
Rscript ~/.workbuddy/skills/microeco-amplicon-analysis/scripts/run_workflow.R \
  --stage all \
  --otu otu_table.csv --sample metadata.csv --tax taxonomy.csv \
  --group Treatment --outdir results
```

分阶段执行：`--stage preprocess|explore|test|all`。

## 6. 继续使用 WorkBuddy 对话

`chat/2026-12-14-session.md` 可直接作为上下文贴给新会话，或在 WorkBuddy 里让它读这个文件续接任务。原始记录 `chat/raw-session.redacted.jsonl.gz` 需要解压后由 WorkBuddy 内部读取，一般用不到。
