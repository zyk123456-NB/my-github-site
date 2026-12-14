# 实测函数签名与输出列名

**生成方式**：下面每个签名都是从本机已安装的包里 `args()` 打印出来的，不是凭记忆写的。
复现：`Rscript ../../reference/dump_api.R`（或把 `dump_api.R` 放同目录跑）。

实测环境：R 4.6.1 (2026-06-24 ucrt)，ggplot2 4.0.5，nnls 1.6，spdep 1.4.3，gstat 2.1.7，sp 2.2.4。

---

## 一、核心函数签名

### 预处理

```r
stats::median(x, na.rm = FALSE, ...)
stats::mad(x, center = median(x), constant = 1.4826, na.rm = FALSE, low = FALSE, high = FALSE)
stats::complete.cases(...)
stats::quantile(x, probs = seq(0, 1, 0.25), na.rm = FALSE, names = TRUE, type = 7, ...)
utils::read.csv(file, header = TRUE, sep = ",", quote = "\"", dec = ".",
                fill = TRUE, comment.char = "", ...)   # 本技能统一 fileEncoding = "UTF-8-BOM"
utils::write.csv(x, file = "", ..., row.names = TRUE, fileEncoding = "")  # 本技能 row.names = FALSE, fileEncoding = "UTF-8"
```

### 评价

```r
# 未装 pkg 时用 mapply 逐行查表，不用 dplyr join（避免额外依赖）
mapply(FUN, ..., MoreArgs = NULL, SIMPLIFY = TRUE, USE.NAMES = TRUE)
cut(x, breaks, labels = NULL, include.lowest = FALSE, right = TRUE, dig.lab = 3, ordered_result = FALSE)
```

### 源解析

```r
stats:::prcomp.default(x, retx = TRUE, center = TRUE, scale. = FALSE, tol = NULL, rank. = NULL, ...)
#   实际调用：prcomp(Z, center = FALSE, scale. = FALSE)  # Z 已 scale() 过

stats::varimax(x, normalize = TRUE, eps = 1e-05)
#   返回 $loadings（class "loadings"）与 $rotmat。
#   注意：$loadings 参与矩阵运算前必须 unclass()，否则报 "requires numeric/complex matrix"

stats::lm(formula, data, subset, weights, na.action, method = "qr", model = TRUE,
          x = FALSE, y = FALSE, qr = TRUE, singular.ok = TRUE, contrasts = NULL, offset, ...)

stats::coef(object, ...)        # 取系数；截距是第 1 个，因子项从第 2 个起
summary(object, ...)$r.squared  # MLR 的决定系数

nnls::nnls(A, b)                # 非负最小二乘，返回 $x（系数）与 $deviance
#   A: 设计矩阵（不能有负值列），b: 响应向量。PMF 的交替更新全靠它。

stats::cor(x, y = NULL, use = "everything", method = c("pearson", "kendall", "spearman"))
```

### 空间

```r
spdep::knearneigh(x, k = 1, longlat = NULL, use_kd_tree = TRUE)
spdep::knn2nb(knn, row.names = NULL, sym = FALSE)
spdep::nb2listw(neighbours, glist = NULL, style = "W", zero.policy = NULL)
#   zero.policy = TRUE 必须给，否则存在无邻居点时整条命令报错

spdep::moran.test(x, listw, randomisation = TRUE,
                  zero.policy = attr(listw, "zero.policy"),
                  alternative = "greater", rank = FALSE, na.action = na.fail,
                  spChk = NULL, adjust.n = TRUE, drop.EI2 = FALSE)
#   $estimate 的第 1 个是 Moran's I，第 2 个是期望值 E[I]；$p.value 是单侧（默认 greater）

sp::coordinates(object) <- value    # 泛型赋值，本技能用 sp::coordinates(d) <- ~ x + y

gstat::variogram(object, ...)       # 公式接口：variogram(z ~ 1, data)
gstat::vgm(psill = NA, model, range = NA, nugget, add.to, anis, kappa = 0.5, ...,
           covtable, Err = 0)
gstat::fit.variogram(object, model, fit.sills = TRUE, fit.ranges = TRUE,
                     fit.method = 7, debug.level = 1, warn.if.neg = FALSE, fit.kappa = FALSE)
#   返回 data.frame：model 是 factor（第 1 行为 Nugget，第 2 行起为结构模型）
#   取模型名必须 as.character(fit$model)[2]，而不是 as.character(fit$model[2])
```

### 绘图

```r
ggplot2::ggsave(filename, plot = get_last_plot(), device = NULL, path = NULL,
                scale = 1, width = NA, height = NA, units = c("in", "cm", "mm", "px"),
                dpi = 300, limitsize = TRUE, bg = NULL, create.dir = FALSE, ...)
#   本技能：ggsave(f, p, width, height, device = "pdf")

ggplot2::scale_fill_gradient2(low, mid, high, midpoint = 0, ...)
ggplot2::scale_y_log10(...)
ggplot2::facet_wrap(facets, ...)
```

### 修复效果

```r
stats:::aggregate.data.frame(x, by, FUN, ..., simplify = TRUE, drop = TRUE)
#   公式接口：aggregate(cbind(a, b) ~ treatment, data = d, FUN = mean)

stats:::t.test.default(x, y = NULL, alternative = c("two.sided", "less", "greater"),
                       mu = 0, paired = FALSE, var.equal = FALSE, conf.level = 0.95, ...)
#   本技能用默认 Welch（var.equal = FALSE）；重复数 < 3 时不给 p 值
```

---

## 二、输出表列名（实测，不是设计稿）

| 文件 | 列 |
|---|---|
| `preprocess_descriptive.csv` | `element, n, min, q25, median, mean, q75, max, sd, cv` |
| `preprocess_outlier_flags.csv` | `sample_id, <元素>_robustZ, <元素>_outlier, ...` |
| `assess_indices.csv` | `sample_id, pH, land_type, <元素>_C, <元素>_S, <元素>_Pi, <元素>_Igeo, ..., Pi_mean, Pi_max, Nemerow, RI, risk_level, class_GB15618` |
| `assess_element_summary.csv` | `element, mean_C, mean_Pi, over_rate, mean_Igeo` |
| `assess_class_count.csv` | `class_GB15618, n, pct` |
| `apportion_correlation.csv` | `element, <元素>...`（对称相关矩阵） |
| `apportion_pca_eigen.csv` | `PC, eigenvalue, variance_pct, cumulative_pct` |
| `apportion_pca_rotated_loadings.csv` | `element, PC1, PC2, ...` |
| `apportion_apcs_mlr_coef.csv` | `element, term, estimate, r2` |
| `apportion_apcs_mlr_contribution.csv` | `element, factor, contribution_pct` |
| `apportion_pmf_profiles.csv` | `source, <元素>...`（**单位化和为 1 的谱，无量纲**） |
| `apportion_pmf_contributions.csv` | `sample_id, Factor1, ...`（与浓度同量纲的贡献量） |
| `apportion_pmf_conc_by_factor.csv` | `sample_id, conc_<元素>...`（贡献 × 谱 = mg/kg，可直接堆叠作图） |
| `apportion_pmf_diagnostics.csv` | `element, R2, SN, Q_expected, Q_model, Q_ratio` |
| `spatial_moran.csv` | `element, morans_I, expected_I, p_value` |
| `spatial_variogram_fit.csv` | `element, model, nugget, psill, range_m, fit_warning` |
| `remediate_effect_by_treatment.csv` | `treatment, avail_drop_pct, grain_drop_pct, n` |
| `remediate_vs_control.csv` | `treatment, control, mean_drop_treat, mean_drop_control, p_value, n` |
| `validation_recovery.csv` | `true_source, matched_factor, profile_r, note, contribution_r`（仅模拟数据） |

---

## 三、三个容易踩的实现细节

1. **`varimax()$loadings` 不能直接进矩阵运算**
   ```r
   lmat <- vr$loadings
   as.vector(unclass(lmat))     # 画热图前必须 unclass
   ```
   报错原文：`Error in ... : requires numeric/complex matrix/vector arguments`。

2. **PMF 的 G/F 尺度不可辨识**
   交替最小二乘每轮都要把因子谱归一化到和为 1，同时把 G 乘上同一个因子，否则会发散到 `Inf`，然后在 `abs(q_old - q) < tol` 处报 `missing value where TRUE/FALSE needed`。

3. **`fit.variogram()` 的 model 列是 factor**
   `as.character(fit$model[2])` 会得到 `NA`（先把长度为 2 的 factor 取子集再转字符），必须写成 `as.character(fit$model)[2]`。
