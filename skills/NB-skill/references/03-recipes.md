# 分阶段配方

所有代码都是本技能脚本里实际跑的写法，可直接复制。变量名与 `run_workflow.R` 一致。

---

## 0. 环境

```r
suppressWarnings(suppressMessages(library(ggplot2)))
install.packages(c("ggplot2", "nnls"))
install.packages(c("spdep", "gstat", "sp"))   # 空间分析才需要
```

中文 Windows 必做（否则含中文的 R 源码直接解析失败）：

```r
Sys.setlocale("LC_CTYPE", "Chinese")   # -> "Chinese_China.936"
```

---

## 1. 预处理

### 读数据

```r
soil <- read.csv("soil.csv", stringsAsFactors = FALSE, check.names = FALSE,
                 fileEncoding = "UTF-8-BOM")
meta <- read.csv("meta.csv", stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
els  <- intersect(c("Cd","Hg","As","Pb","Cr","Cu","Ni","Zn"), names(soil))
soil <- merge(soil, meta, by = "sample_id")
```

### 未检出与负值

```r
mdl <- 0.01                      # 方法检出限，按你的方法填
for (e in els) {
  v <- soil[[e]]
  v[grepl("^(ND|<|未检出)", trimws(as.character(v)))] <- NA
  v <- suppressWarnings(as.numeric(v))
  v[!is.na(v) & v < 0] <- NA
  soil[[e]] <- v
}
n_nd <- sum(sapply(soil[els], function(v) sum(is.na(v))))
soil[els] <- lapply(soil[els], function(v) { v[is.na(v)] <- mdl / 2; v })   # 或整行剔除
```

### 异常值：只标记不删

```r
flag <- function(v) { z <- (v - median(v)) / mad(v); abs(z) > 3.5 }
sapply(soil[els], function(v) sum(flag(v), na.rm = TRUE))
```

> 删点会让统计量好看，但必须能说出为什么那个点错了（记录错误、采样污染、点位打错）。仅凭数值偏离就删，是可复现性灾难。

### 检查项（缺一个就会在后面翻车）

```r
range(soil$pH)                      # 必须落在背景值/限值的分档范围内
unique(soil$land_type)              # 必须标准化成 水田 / 其他 / 果园
sapply(soil[els], max)              # 数量级是否像 mg/kg
```

---

## 2. 评价：按 pH 与地类查限值

```r
scr <- read.csv("GB15618-2018-screening.csv", fileEncoding = "UTF-8-BOM")
itv <- read.csv("GB15618-2018-intervention.csv", fileEncoding = "UTF-8-BOM")

lookup_std <- function(std, element, land_type, ph) {
  s <- std[std$element == element, ]
  if (!nrow(s)) return(NA_real_)
  if ("land_type" %in% names(s)) {
    lt <- if (all(s$land_type == "全部")) "全部"
          else if (land_type %in% s$land_type) land_type else "其他"
    s <- s[s$land_type == lt, ]
  }
  hit <- which((is.na(s$ph_min_exclusive) | ph > s$ph_min_exclusive) &
                 (is.na(s$ph_max_inclusive) | ph <= s$ph_max_inclusive))
  if (!length(hit)) NA_real_ else s$value_mg_kg[hit[1]]
}

lf <- function() NULL   # 占位，下面逐元素用
soil$Cd_S <- mapply(function(p, l) lookup_std(scr, "Cd", l, p), soil$pH, soil$land_type)
soil$Cd_Pi <- soil$Cd / soil$Cd_S
```

### 四个指数（全部逐样本）

```r
bg <- c(Cd = 0.12, Hg = 0.05, As = 9, Pb = 25, Cr = 60, Cu = 20, Ni = 28, Zn = 65)  # 研究区实测值，示例

soil$Cd_Igeo <- log2(soil$Cd / (1.5 * bg["Cd"]))
soil$Cd_EF   <- soil$Cd / bg["Cd"]                                  # 无参比元素时的简化式
TRI <- c(Cd = 30, Hg = 40, As = 10, Pb = 5, Cr = 2, Cu = 5, Ni = 5, Zn = 1)
soil$RI <- rowSums(sapply(els, function(e) TRI[[e]] * soil[[e]] / bg[[e]]))
```

### Nemerow 与类别

```r
pi <- as.matrix(soil[paste0(els, "_Pi")])
soil$Nemerow <- sqrt((rowMeans(pi, na.rm = TRUE)^2 + apply(pi, 1, max, na.rm = TRUE)^2) / 2)

over_scr  <- apply(pi > 1, 1, any, na.rm = TRUE)
over_int  <- Reduce(`|`, lapply(intersect(els, itv$element), function(e)
  soil[[e]] > mapply(function(p) lookup_std(itv, e, "全部", p), soil$pH)))
soil$class_GB15618 <- ifelse(over_int, "严格管控类",
                       ifelse(over_scr, "安全利用类", "优先保护类"))
```

---

## 3. 源解析

### 相关 + PCA + 方差解释

```r
X <- log(pmax(as.matrix(soil[els]), mdl / 10))     # 浓度右偏，取对数
cm <- cor(X)
pca <- prcomp(scale(X), center = FALSE, scale. = FALSE)
ev  <- pca$sdev^2
k0  <- sum(ev > 1)                                  # 因子数起点，不是结论
vr  <- varimax(pca$rotation[, seq_len(3)])          # 3 为试算值
round(unclass(vr$loadings), 3)                      # 载荷 > 0.5 记为该因子主导元素
```

### APCS-MLR

```r
apcs_mlr <- function(X, k) {
  pca <- prcomp(scale(X), center = FALSE, scale. = FALSE)
  vr  <- varimax(pca$rotation[, seq_len(k)])
  L   <- vr$loadings
  S   <- pca$x[, seq_len(k)] %*% vr$rotmat
  z0  <- -colMeans(X) / apply(X, 2, sd)             # 全零浓度样本的标准化值
  APCS <- sweep(S, 2, as.numeric(z0 %*% L), "-")
  models <- lapply(seq_len(ncol(X)), function(j)
    lm(X[, j] ~ APCS))
  list(APCS = APCS, models = models)
}
```

贡献率：对每个元素，`coef_k * APCS_k` 是该样本中因子 k 贡献的浓度，除以预测总量取均值。

```r
m <- am$models[[j]]; cf <- coef(m)[-1]
parts <- sweep(am$APCS, 2, cf, "*")
pct   <- 100 * colMeans(parts) / mean(rowSums(parts) + coef(m)[1])
```

> 常见问题：**贡献率是负数**。原因是 MLR 截距为负或某因子系数为负。处理办法：报告原始结果并说明，或用非负约束的 PMF 结果作为主报告；不要把负值改成 0 再归一化——那是篡改。

### PMF（三步）

```r
sigma <- sqrt((0.1 * abs(Xc))^2 + (mdl / 3)^2)     # 不确定度：比例项与检出限合成

# 1) 初始化：每个因子谱 = 均值谱 × 逐元素随机权重（不能共用同一形状，否则塌缩）
# 2) 交替 NNLS
for (i in seq_len(n)) G[i, ]  <- nnls(t(F / sigma[i, ]), Xc[i, ] / sigma[i, ])$x
for (j in seq_len(m)) F[, j]  <- nnls(G / sigma[, j],  Xc[, j] / sigma[, j])$x
# 3) 每轮归一化谱到和为 1、G 同步放大（否则发散）
s <- rowSums(F); F <- F / s; G <- sweep(G, 2, s, "*")

# 诊断
Q      <- sum(((Xc - G %*% F) / sigma)^2)
Q_exp  <- n * m - k * (n + m)
R2_j   <- cor(Xc[, j], (G %*% F)[, j])^2
```

### 因子数怎么定

| 依据 | 做法 | 注意 |
|---|---|---|
| 特征值 > 1 | `sum(ev > 1)` | 只是起点；土壤数据常有 2–5 个 |
| Q/Qexp | 接近 1 说明不确定度设定合理 | 明显 > 1 通常是 σ 估小了，或因子数不够 |
| 元素 R² | 每个元素都应有合理拟合 | 某个元素 R² 很低，说明它不在任何因子里 |
| 可解释性 | 谱形是否对应已知源 | **唯一的最终裁决** |

---

## 4. 空间

```r
library(spdep)
nb <- knn2nb(knearneigh(as.matrix(soil[c("x", "y")]), k = 4))
lw <- nb2listw(nb, style = "W", zero.policy = TRUE)
moran.test(log(soil$Cd), lw, zero.policy = TRUE)     # $estimate[1] = Moran's I
```

```r
library(gstat); library(sp)
d <- data.frame(x = soil$x, y = soil$y, z = log(soil$Cd))
coordinates(d) <- ~ x + y
vg  <- variogram(z ~ 1, d)
fit <- fit.variogram(vg, vgm(c("Sph", "Exp", "Gau")))
as.character(fit$model)[2]      # 模型名；不要写 as.character(fit$model[2])
```

变程 `range` 的物理解读：空间自相关消失的距离。变程远小于采样间距 → 说明这个尺度上采不到格局，别硬画插值图。

---

## 5. 修复效果

```r
d$avail_drop_pct <- 100 * (d$available_before - d$available_after) / d$available_before
d$grain_drop_pct <- 100 * (d$grain_before - d$grain_after) / d$grain_before
aggregate(cbind(avail_drop_pct, grain_drop_pct) ~ treatment, data = d, FUN = mean)
t.test(d$avail_drop_pct[d$treatment == "Lime"], d$avail_drop_pct[d$treatment == "CK"])
```

必须同时给出的三样：**对照降幅**、**重复数**、**生物量是否变化**。只报处理组降 35% 而不报对照降 5%，等于把田间波动记在钝化剂头上。

---

## 6. 数据模板

`soil.csv`

```
sample_id,Cd,Hg,As,Pb,Cr,Cu,Ni,Zn
S01,0.42,0.08,12.3,28.1,68.2,25.4,30.1,88.5
```

`meta.csv`

```
sample_id,x,y,pH,land_type,group
S01,7000,5000,5.5,水田,acid
```

`background.csv`

```
element,background
Cd,0.12
Hg,0.05
```

`remediation.csv`

```
plot_id,treatment,element,soil_total,available_before,available_after,grain_before,grain_after,biomass_before,biomass_after
P01,CK,Cd,0.72,0.26,0.25,0.09,0.088,8.6,8.7
```
