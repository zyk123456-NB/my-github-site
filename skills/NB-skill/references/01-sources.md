# 依据来源与本地文档索引

本技能不引用任何未核对的内容。下面区分三类东西：

- **已核对原文**：从官方 PDF 提取、逐字校对过的条文与数值
- **仅经典转引**：公式本身在教科书与文献中高度一致，但未逐页核对原始出版物
- **必须由用户提供**：本地背景值、农产品限量、排放源清单

---

## 一、GB 15618-2018《土壤环境质量 农用地土壤污染风险管控标准（试行）》

**核对方式**：官方发布稿 PDF 已下载并提取文字层，存于
`C:/Users/admin/.workbuddy/references/nb-skill-docs/gb15618-2018.pdf`
（提取文本：同目录 `gb15618_p2-5.txt`、`gb15618_p5-7.txt`）。
数值已录入 `data/GB15618-2018-screening.csv` 与 `data/GB15618-2018-intervention.csv`。

发布 2018-06-22，实施 2018-08-01，代替 GB 15618-1995。

### 4.1.1（基本项目，必测）

> 农用地土壤污染风险筛选值的基本项目为必测项目，包括镉、汞、砷、铅、铬、铜、镍、锌，风险筛选值见表 1。

### 表 1 风险筛选值（单位 mg/kg）——**按 pH 与地类分档**

| 序号 | 项目 | 地类 | pH≤5.5 | 5.5<pH≤6.5 | 6.5<pH≤7.5 | pH>7.5 |
|---|---|---|---|---|---|---|
| 1 | 镉 | 水田 | 0.3 | 0.4 | 0.6 | 0.8 |
| 1 | 镉 | 其他 | 0.3 | 0.3 | 0.3 | 0.6 |
| 2 | 汞 | 水田 | 0.5 | 0.5 | 0.6 | 1.0 |
| 2 | 汞 | 其他 | 1.3 | 1.8 | 2.4 | 3.4 |
| 3 | 砷 | 水田 | 30 | 30 | 25 | 20 |
| 3 | 砷 | 其他 | 40 | 40 | 30 | 25 |
| 4 | 铅 | 水田 | 80 | 100 | 140 | 240 |
| 4 | 铅 | 其他 | 70 | 90 | 120 | 170 |
| 5 | 铬 | 水田 | 250 | 250 | 300 | 350 |
| 5 | 铬 | 其他 | 150 | 150 | 200 | 250 |
| 6 | 铜 | 果园 | 150 | 150 | 200 | 200 |
| 6 | 铜 | 其他 | 50 | 50 | 100 | 100 |
| 7 | 镍 | — | 60 | 70 | 100 | 190 |
| 8 | 锌 | — | 200 | 200 | 250 | 300 |

注（原文）：
> ① 重金属和类金属砷均按元素总量计。
> ② 对于水旱轮作地，采用其中较严格的风险筛选值。

### 表 3 风险管制值（单位 mg/kg）——**不分地类，只按 pH**

| 序号 | 项目 | pH≤5.5 | 5.5<pH≤6.5 | 6.5<pH≤7.5 | pH>7.5 |
|---|---|---|---|---|---|
| 1 | 镉 | 1.5 | 2.0 | 3.0 | 4.0 |
| 2 | 汞 | 2.0 | 2.5 | 4.0 | 6.0 |
| 3 | 砷 | 200 | 150 | 120 | 100 |
| 4 | 铅 | 400 | 500 | 700 | 1000 |
| 5 | 铬 | 800 | 850 | 1000 | 1300 |

注意：**管制值只有镉、汞、砷、铅、铬五项**；铜、镍、锌无管制值。

### 表 2 其他项目筛选值（选测）

六六六总量 0.10、滴滴涕总量 0.10、苯并[a]芘 0.55（mg/kg）。

### 6.1–6.3（使用规则，逐字摘录）

> **6.1** 当土壤中污染物含量等于或者低于表 1 和表 2 规定的风险筛选值时，农用地土壤污染风险低，一般情况下可以忽略；高于表 1 和表 2 规定的风险筛选值时，可能存在农用地土壤污染风险，应加强土壤环境监测和农产品协同监测。
>
> **6.2** 当土壤中镉、汞、砷、铅、铬的含量高于表 1 规定的风险筛选值、等于或低于表 3 规定的风险管制值时，可能存在食用农产品不符合质量安全标准等土壤污染风险，原则上应当采取农艺调控、替代种植等安全利用措施。
>
> **6.3** 当土壤中镉、汞、砷、铅、铬的含量高于表 3 规定的风险管制值时，食用农产品不符合质量安全标准等农用地土壤污染风险高，且难以通过安全利用措施降低食用农产品不符合质量安全标准等农用地土壤污染风险，原则上应当采取禁止种植食用农产品、退耕还林等严格管控措施。
>
> **6.4** 土壤环境质量类别划分应以本标准为基础，结合食用农产品协同监测结果，依据相关技术规定进行划定。

**技能中的落地方式**：`run_workflow.R` 的 `class_GB15618` 列就是按 6.1–6.3 实现的三分类（优先保护类 / 安全利用类 / 严格管控类），6.4 的限定在 `references/04-conclusions.md` 里被列为必须声明的限制。

### 监测要求（7.1、7.2、表 4）

点位布设执行 HJ/T 166；分析方法按表 4（如 GB/T 17141 石墨炉 AAS 测铅镉、HJ 680 微波消解/原子荧光测汞砷、HJ 803 王水提取-ICP-MS 测 12 种金属）。写方法学部分时**必须写出实际使用的分析方法编号**，否则数据不可比。

---

## 二、评价指数与源解析方法（原始文献）

| 方法 | 出处 | 核对状态 |
|---|---|---|
| 地累积指数 Igeo | Müller G. 1969. Index of geoaccumulation in sediments of the Rhine River. *Geojournal* 2:108–118 | 仅经典转引（公式：`Igeo = log2(Ci / (1.5·Bi))`） |
| 潜在生态风险 RI | Hakanson L. 1980. An ecological risk index for aquatic pollution control: a sedimentological approach. *Water Research* 14(8):975–1001 | 仅经典转引（毒性系数 Tr 见表） |
| 富集因子 EF | Sutherland R.A. 2000. Bed sediment-associated trace metals in an urban stream, Oahu, Hawaii. *Environmental Geology* 39:611–627 | 仅经典转引 |
| 内梅罗综合指数 | Nemerow N.L. *Scientific Stream Pollution Analysis*, McGraw-Hill, 1974 | 仅经典转引（工程界通用形式） |
| APCS-MLR | Thurston G.D., Spengler J.D. 1985. A quantitative assessment of source contributions to inhalable particulate matter pollution in metropolitan Boston. *Atmospheric Environment* 19(1):9–25 | 仅经典转引 |
| PMF | Paatero P., Tapper U. 1994. Positive matrix factorization: a non-negative factor model with optimal utilization of error estimates of data values. *Environmetrics* 5(2):111–126 | 仅经典转引 |
| PMF 软件与判据 | USEPA. *Positive Matrix Factorization (PMF) 5.0 Fundamentals and User Guide* | 未取得原文（EPA 站点对脚本请求返回 403）。**Q/Qexp、S/N、残差判据的具体阈值请以该手册当前版本为准**，本技能只报告数值、不硬编码阈值 |
| 空间自相关 | Moran P.A.P. 1950. Notes on continuous stochastic phenomena. *Biometrika* 37:17–23；实现用 `spdep` | 仅经典转引 |

> 「仅经典转引」的含义：公式在所有教科书与软件实现中一致，但本技能没有逐页核对 1969/1980 年的原始期刊页。论文引用时按上表信息引用即可；若审稿要求原文页码，需自行调阅。

---

## 三、必须由用户提供、技能不代填

| 项目 | 为什么不能内置 |
|---|---|
| 研究区土壤背景值（`background.csv`） | 背景值随母质、成土过程变化极大；《中国土壤元素背景值》(1990) 的省级均值也不能替代点位所在母质单元的实测值 |
| 农产品重金属限量（如 GB 2762 系列） | 按作物种类、部位、加工形态分档，且标准会修订；本技能统一要求以 `grain_limit` 列形式提供 |
| 本地排放源清单 | 因子解释的合法性来源。没有企业类型、方位、距离、风向数据，任何"工业源/交通源"的命名都是猜的 |
| 同位素数据（Pb/Cd） | 若要做定量源解析的独立验证，Pb 同位素比值是常用手段，但需专门测样 |

---

## 四、本地文档索引

| 路径 | 内容 |
|---|---|
| `~/.workbuddy/references/nb-skill-docs/gb15618-2018.pdf` | 标准官方发布稿 |
| `~/.workbuddy/references/nb-skill-docs/gb15618_p2-5.txt` | 第 2–5 页文字层（术语、表 1） |
| `~/.workbuddy/references/nb-skill-docs/gb15618_p5-7.txt` | 第 5–7 页文字层（表 3、6.1–6.4、监测要求） |
| `data/GB15618-2018-screening.csv` | 表 1 结构化（56 行） |
| `data/GB15618-2018-intervention.csv` | 表 3 结构化（20 行） |

**文件不存在时怎么办**：脚本仍能运行（限值在 `data/` 里），但涉及"引用条文原话"的写作必须回标准原文核对。不要凭记忆写条文。

### 检索配方

```bash
# 标准原文里的条文
grep -n "管制值" ~/.workbuddy/references/nb-skill-docs/gb15618_p5-7.txt

# PDF 文字层里被转义的字符还原
python -c "import re,sys;s=open('gb15618_p5-7.txt',encoding='utf-8').read();print(re.sub(r'<U\+([0-9A-Fa-f]{4})>',lambda m:chr(int(m.group(1),16)),s))"

# 本技能里某个指数怎么算
grep -n "Igeo\|Nemerow\|RI" scripts/run_workflow.R
```
