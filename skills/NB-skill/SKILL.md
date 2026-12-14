---
name: nb-skill
description: 农用地土壤重金属污染溯源与恢复的完整分析工作流。覆盖 GB 15618-2018 风险类别划分、Pi/Nemerow/Igeo/EF/RI 污染与生态风险评价、PCA + APCS-MLR + PMF 源解析、Moran's I 与半变异函数空间格局、钝化/植物提取/农艺调控的效果评价与结论撰写。当用户要处理农田土壤重金属浓度数据、做来源解析、生态风险评估、修复效果分析或写相关论文/作业时使用。
---

# 农用地土壤重金属：溯源与恢复

从一份「采样点 × 元素浓度」表出发，走到可写进论文的结论。五个阶段固定顺序执行，每阶段都有明确的输入要求、输出表和必须声明的限制。

## 触发场景

- 手里有农田/耕地土壤的 Cd、Hg、As、Pb、Cr、Cu、Ni、Zn（任意子集）浓度数据
- 需要判断污染程度、划分 GB 15618-2018 风险类别、算生态风险
- 需要做来源解析（主成分/APCS-MLR/PMF）并给出贡献率
- 需要看空间分布是否成片、是否有热点
- 有钝化剂/植物提取/农艺调控的对比试验数据，要评价效果
- 要写论文的「结果与分析」「讨论」部分

## 五阶段流程

| 阶段 | 做什么 | 关键产出 |
|---|---|---|
| 1 预处理 | 单位与量纲核查、未检出（ND/<MDL）处理、缺失、稳健 z 异常值标记、元数据合并 | `01_clean_soil.csv`、描述统计、异常标记表 |
| 2 评价 | Pi、内梅罗、Igeo、EF、RI，GB 15618-2018 类别划分 | `assess_indices.csv`、元素汇总、类别计数 |
| 3 源解析 | 相关矩阵、PCA 载荷与方差解释、APCS-MLR 贡献率、PMF 因子谱与贡献 | `apportion_*.csv` 共 10 张 |
| 4 空间 | Moran's I（全局）、半变异函数拟合、空间气泡图 | `spatial_moran.csv`、`spatial_variogram_fit.csv` |
| 5 修复 | 有效态降幅、籽粒降幅、生物量变化、与对照比较 | `remediate_*.csv` |

## 命令

```bash
# 0) 环境自检（先跑这个）
Rscript scripts/check_env.R

# 1) 用模拟数据跑通全流程（已知源谱，可验证还原度）
Rscript scripts/make_demo_data.R --outdir data/demo
Rscript scripts/run_workflow.R --stage all \
  --soil data/demo/soil.csv --meta data/demo/meta.csv \
  --bg data/demo/background.csv --remediation data/demo/remediation.csv \
  --outdir results --factors 3
Rscript scripts/validate_recovery.R --profiles results/tables/apportion_pmf_profiles.csv \
  --g results/tables/apportion_pmf_contributions.csv

# 2) 换成自己的数据
Rscript scripts/run_workflow.R --stage all \
  --soil soil.csv --meta meta.csv --bg background.csv \
  --outdir results --group group --factors 3
```

分阶段：`--stage preprocess|assess|apportion|spatial|remediate|all`。
其他参数：`--na mdl`（未检出按 MDL/2 替代，默认 drop）、`--mdl 0.01`、`--unc_prop 0.1`（PMF 不确定度比例）、`--knn 4`、`--nstart 20`、`--seed`、`--font`（图内中文字体）。

## 输入表要求

`soil.csv`：`sample_id` + 元素列（列名必须是 `Cd Hg As Pb Cr Cu Ni Zn` 之一或多者，单位 mg/kg）
`meta.csv`：`sample_id` + `pH` + `land_type`（取 `水田`/`其他`/`果园`）+ 可选 `x`/`y`（米）+ 可选分组列
`background.csv`：`element,background`（**研究区实测背景值**，不是全国均值）
`remediation.csv`：`treatment, available_before, available_after, grain_before, grain_after`（+ 可选 `biomass_before/after`）

## 硬性规则（违反任何一条即为无效分析）

1. **GB 15618-2018 的限值必须按 pH 分档、按地类取**，不能全表用一个数。表 1（筛选值）与表 3（管制值）已内置在 `data/`，直接来自标准原文（核对方式见 `references/01-sources.md`）。
2. **Igeo、EF、RI 必须用研究区背景值**。用全国均值代替是常见错误，会系统性偏移。缺 `--bg` 时脚本只跳过这三项并明确提示，不会用默认值糊过去。
3. **类别划分 ≠ 农产品超标判定**。标准 6.4 明确要求结合农产品协同监测，单靠土壤浓度只能给出「原则上应采取什么措施」。
4. **源解析的因子解释不能只靠载荷**。载荷 >0.5 只说明该元素在该因子里占比高，是否叫「工业源」必须结合本地企业清单、风向、地形、同位素等外部证据。没有证据时写「因子 1（Cr-Ni 主导）」而不是「电镀源」。
5. **PMF 的因子数与旋转不唯一**。`--factors` 从特征值 >1 起步只是起点，最终因子数要报告 Q/Qexp、各元素 R²，并说明试过哪些 k。
6. **修复效果不能只报降幅**。必须同时报告对照（CK）变化、重复数、以及是否影响产量（生物量）；单组 3–4 个重复的 t 检验只能作为参考。

## 验收清单

分析做完后逐条核对：

- [ ] 单位统一 mg/kg，干重还是鲜重已写明；是否测总量（王水/四酸消解）已写明
- [ ] 未检出数量与处理方式（MDL/2 或剔除）已报告
- [ ] 用了哪个 pH 分档、哪种地类（水田/其他/果园）已写明
- [ ] 背景值来源与年份已写明，且是研究区或邻近区域实测值
- [ ] 元素列表与实际检测项目完全一致，没有多写没测的元素
- [ ] 源解析报告了因子数、Q/Qexp、各元素 R²，以及因子解释所依据的外部证据
- [ ] 空间分析报告了邻接方式（KNN k 值）与 Moran's I 的 P 值
- [ ] 修复试验报告了重复数、对照处理、产量影响
- [ ] 所有图的坐标轴单位、显著性标记齐全

## 环境基线（本技能实测通过的环境）

- R 4.6.1（Windows），locale 必须能表示中文，否则中文标签写成 `<U+XXXX>`
- 必需：`ggplot2`、`nnls`
- 可选：`spdep`（Moran's I）、`gstat` + `sp`（半变异函数）
- 脚本源码全程 ASCII，中文标签用 `\uXXXX` 转义写入 —— 中文 Windows 的 `LC_CTYPE=C` 会让含中文的 R 源码直接解析失败，这是实测踩过的坑

## 已知坑

| 现象 | 原因 | 处理 |
|---|---|---|
| `unexpected invalid token` 且报错行含中文 | R 源码含中文 + `LC_CTYPE=C` | 脚本开头设 `Sys.setlocale("LC_CTYPE","Chinese")`，源码保持 ASCII |
| CSV 里出现 `<U+6C34>` | 同上，写文件时被转义 | 同上；读取时用 `fileEncoding="UTF-8-BOM"` |
| `duplicate 'row.names' are not allowed` | CSV 字段里带逗号（如 `(0,5.5]`）导致列错位 | 分档标签写成 `0-5.5`，不要用区间记法 |
| PMF 报 `missing value where TRUE/FALSE needed` | G/F 尺度不可辨识，交替最小二乘发散到 Inf | 每轮把因子谱归一化到和为 1、G 同步缩放 |
| PMF 某个因子变成常数 | 所有因子用同一形状初始化而塌缩 | 因子谱用逐元素随机权重初始化，并对塌缩因子重新播种 |
| 变异函数拟合 warning: singular model | 样本少、滞后距不足 | 结果表已有 `fit_warning` 列，解释时说明 |

## 参考文件

| 文件 | 内容 |
|---|---|
| `references/01-sources.md` | 标准条文原文摘录、方法原始文献、本地文档索引与检索配方 |
| `references/02-api-map.md` | 实际调用到的函数签名（从已安装包 dump，非记忆）、输出表列名 |
| `references/03-recipes.md` | 各阶段可复制代码、数据模板、常见改法 |
| `references/04-conclusions.md` | 结果字段 → 结论句式、证据强度分层、必须声明的限制 |
| `references/05-formulas.md` | 每个指数的公式、出处、参数依据，以及本技能做过的验证结果 |

## 验证状态（写论文时可直接引用的可信度）

- 全流程在 8% 乘性噪声的模拟数据上跑通（60 样本 × 8 元素 × 3 已知源）
- PMF 还原 3 个已知源谱：r = 0.84 / 0.99 / 0.84，一一对应；Q/Qexp = 1.79
- 各元素拟合 R² 0.62–0.93（Cr 最低，因其变化主要由母质决定、与其余元素共线）
- APCS-MLR 与 PMF 的因子贡献率可对照，但**两者数值不会完全一致**，差异本身就是不确定性的一部分
