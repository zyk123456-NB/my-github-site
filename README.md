# my-github-site

个人站点与可复用工具集。根目录 `index.html` 为 GitHub Pages 首页。

## analysis/ — AI4S 数据分析与可视化项目

**农用地土壤重金属污染溯源与生态风险评价**：以自建 SKILL `NB-skill` 驱动，完成「预处理 → 污染与生态风险评价 → 源解析（PCA / APCS-MLR / PMF）→ 空间格局 → 修复效果」五阶段分析，产出 17 张结果表、8 张图与完整调用记录。

- 在线报告：<https://zyk123456-NB.github.io/my-github-site/analysis/>
- 调用记录：[`records/2026-12-14/nb-skill-run.md`](records/2026-12-14/nb-skill-run.md)
- 数据性质：NB-skill 内置模拟数据集（60 样本 × 8 元素 × 3 已知源），用于方法验证，非实测数据

## records/

工作过程存档，按日期分目录。

- [`records/2026-12-14/`](records/2026-12-14/) — 16S 文献清单 + microeco 技能建设全过程 + R 4.6.1 冒烟测试结果（含会话记录）；NB-skill 全流程调用记录

## skills/NB-skill

农用地土壤重金属污染溯源与恢复技能（WorkBuddy 用户级 skill）。以 **GB 15618-2018 官方发布稿原文** 为限值依据，覆盖「预处理 → 污染与生态风险评价 → 源解析（PCA/APCS-MLR/PMF）→ 空间格局 → 修复效果 → 结论」五阶段。

### 安装

```bash
git clone --depth 1 https://github.com/zyk123456-NB/my-github-site.git
mkdir -p ~/.workbuddy/skills
cp -r my-github-site/skills/NB-skill ~/.workbuddy/skills/
```

Windows 下目标目录为 `%USERPROFILE%\.workbuddy\skills\`；也可直接解压 `skills/NB-skill.zip`。

### 依赖与自检

```r
install.packages(c("ggplot2", "nnls"))          # 必需
install.packages(c("spdep", "gstat", "sp"))     # 空间分析才需要
```

```bash
Rscript ~/.workbuddy/skills/NB-skill/scripts/check_env.R
```

### 使用

```bash
Rscript scripts/make_demo_data.R --outdir data/demo         # 生成模拟数据（已知源谱）
Rscript scripts/run_workflow.R --stage all \
  --soil data/demo/soil.csv --meta data/demo/meta.csv \
  --bg data/demo/background.csv --remediation data/demo/remediation.csv \
  --outdir results --factors 3
Rscript scripts/validate_recovery.R --profiles results/tables/apportion_pmf_profiles.csv
```

换成自己的数据只需替换 `--soil/--meta/--bg` 三个文件，见 `references/03-recipes.md` 的数据模板。

### 文件

| 文件 | 内容 |
|---|---|
| `SKILL.md` | 触发场景、五阶段流程、6 条硬性规则、验收清单、已知坑 |
| `references/01-sources.md` | GB 15618-2018 表 1/表 3 与 6.1–6.4 条文原文摘录、方法原始文献、核对状态 |
| `references/02-api-map.md` | 从已安装包 `args()` 实测的函数签名、18 张输出表的实际列名 |
| `references/03-recipes.md` | 各阶段可复制代码、数据模板、常见改法 |
| `references/04-conclusions.md` | 结果字段 → 结论句式、证据强度分层、必须声明的限制 |
| `references/05-formulas.md` | Pi/Nemerow/Igeo/EF/RI/APCS-MLR/PMF 公式与出处、验证结果 |
| `data/*.csv` | GB 15618-2018 表 1（56 行）与表 3（20 行）结构化 |
| `scripts/*.R` | 环境自检、全流程执行器、模拟数据生成、还原度验证 |

### 验证状态

模拟数据（60 样本 × 8 元素 × 3 已知源，8% 噪声）上：PMF 还原源谱 r = 0.84 / 0.99 / 0.84 且一一对应，元素拟合 R² 0.62–0.93，Q/Qexp = 1.79（提示默认不确定度偏小）。该验证只对模拟数据有效，真实数据不存在真值。

## skills/microeco-amplicon-analysis

16S/ITS 扩增子测序数据分析技能（WorkBuddy 用户级 skill），以 microeco 官方教程为唯一依据，覆盖「建库 → 预处理/归一化 → 探索与可视化 → 统计检验与建模 → 结论」完整流程。

### 安装

```bash
git clone --depth 1 https://github.com/zyk123456-NB/my-github-site.git
mkdir -p ~/.workbuddy/skills
cp -r my-github-site/skills/microeco-amplicon-analysis ~/.workbuddy/skills/
```

Windows 下目标目录为 `%USERPROFILE%\.workbuddy\skills\`；也可直接解压 `skills/microeco-amplicon-analysis.zip` 到该目录。

技能需要本地存有官方教程源码（供检索函数与参数，避免臆造）：

```bash
git clone --depth 1 https://github.com/ChiLiubio/microeco_tutorial.git \
  ~/.workbuddy/references/microeco_tutorial
```

路径可用环境变量 `MICROECO_DOCS` 覆盖。

### 依赖

- R ≥ 4.2（本项目在 R 4.6.1 + microeco 2.5.0 上验证）
- 必需：`microeco`
- 按需：`FSA`（KW_dunn）、`rcompanion`（差异丰度图字母）、`seqinr`（保存代表序列）、`GUniFrac`（UniFrac）、`picante`（Faith PD）、`ggpubr`（部分 plot_alpha 类型）、`file2meco` + `rhdf5`（读取 QIIME 2 输出）、`agricolae`（ANOVA 多重比较）

```r
install.packages(c("microeco", "FSA", "rcompanion", "seqinr",
                   "GUniFrac", "picante", "ggpubr", "agricolae"))
install.packages("BiocManager"); BiocManager::install("rhdf5")
install.packages("file2meco")
```

### 使用

```bash
Rscript scripts/check_env.R
Rscript scripts/run_workflow.R --stage all --outdir results --group Group
Rscript scripts/run_workflow.R --stage test --otu otu.csv --sample meta.csv --tax tax.csv --group Treatment
```

`--stage` 可选 `preprocess` / `explore` / `test` / `all`；不给 `--otu` 时使用 microeco 自带示例数据自检。

### 文件

| 文件 | 内容 |
|---|---|
| `SKILL.md` | 触发条件、五阶段流程、防臆造规则、验收清单、常见坑、环境基线 |
| `references/01-doc-index.md` | 教程章节与类的对照、grep 检索配方 |
| `references/02-api-map.md` | 只收录教程原文出现过的调用形式与实测结果列名 |
| `references/03-recipes.md` | 各阶段可复制配方（含 QIIME 2 导入） |
| `references/04-conclusions.md` | 结果字段 → 结论句式、证据强度分层、必须声明的限制 |
| `scripts/check_env.R` | 环境与文档自检 |
| `scripts/run_workflow.R` | 分阶段执行器，输出图表与 `sessionInfo` |

### 来源与许可

内容整理自 microeco 官方教程仓库（https://github.com/ChiLiubio/microeco_tutorial，CC0 1.0 Universal）与其在线渲染版。microeco R 包本体为 GPL-3，本仓库不包含其源码。
