# NB-skill 调用记录（2026-12-14）

本文件是作业要求中的「工作流调用记录」：记录技能从安装、自检到跑完全流程的实际命令与输出，便于复现。

## 1. 环境

本机原无 R。首次尝试用 winget 安装 R 4.6.2，安装器被系统安全策略拦截（退出码 1，无日志）。改用 micromamba 在用户目录创建独立环境：

```bash
micromamba create -y -p C:/m/envs/rnb -c conda-forge \
  r-base=4.4 r-ggplot2 r-nnls
micromamba install -y -p C:/m/envs/rnb -c conda-forge r-spdep r-sp
```

> **踩坑记录**：第一次把环境建在 `C:/Users/<user>/AppData/Local/mamba` 下，mamba 反复报
> `Invalid package cache ... libstdcxx-devel ... is missing` 并终止。
> 原因是该包内某个头文件的完整路径达 **265 字符**，超过 Windows 260 字符路径上限，解压时被截断。
> 把根目录改到 `C:/m`（路径降至 235 字符）后一次装成功。**这是本次最花时间的一个坑。**

最终环境：R 4.5.3 (x86_64-w64-mingw32/ucrt)、ggplot2 4.0.5、nnls 1.6、spdep 1.4.2、sp 2.2.3。

## 2. 环境自检

```bash
Rscript scripts/check_env.R
```

输出（关键行）：

```
[OK  ] R >= 4.2                 4.5.3
[OK  ] LC_CTYPE can hold Chinese  Chinese_China.936
[OK  ] ggplot2                   essential
[OK  ] nnls                      essential
[OK  ] spdep                     1.4.2
[OK  ] GB15618-2018-screening.csv  56 rows
[OK  ] GB15618-2018-intervention.csv  20 rows
All essential checks passed.
```

## 3. 生成模拟数据

```bash
Rscript scripts/make_demo_data.R --outdir data/demo
```

```
Simulated data written to: .../data/demo
  samples: 60  elements: 8  sources: 3
  Simulated data for method validation only; not real measurements.
```

产物：`soil.csv`、`meta.csv`、`background.csv`、`remediation.csv`、`truth_profiles.csv`、`truth_contributions.csv`。

## 4. 跑五阶段全流程

```bash
Rscript scripts/run_workflow.R --stage all \
  --soil data/demo/soil.csv --meta data/demo/meta.csv \
  --bg data/demo/background.csv --remediation data/demo/remediation.csv \
  --outdir results --factors 3
```

关键输出：

```
[stage 1] 60 samples, 8 elements: Cd, Hg, As, Pb, Cr, Cu, Ni, Zn
          15 flagged as suspected outliers (robust z > 3.5), flagged not removed
[stage 2] 安全利用类: 52 (86.7%)   优先保护类: 8 (13.3%)
[stage 3] components with eigenvalue > 1: 2; using k = 3
          PMF: Q = 494.8, Q/Qexp = 1.793, min R2 = 0.619
[stage 4] neighbours: KNN k=4 over 60 samples
          largest |I|: Pb (I = 0.173, P = 0.0124)
          gstat/sp not installed, semivariogram skipped
[stage 5] Lime (n=4): available fraction -35.7%, grain concentration -31.5%
          Biochar (n=4): -21.6% / -14.4%
          CK (n=4): -5.4% / -1.5%
Done. 17 tables, 8 figures
```

**关于 gstat**：conda-forge 的 `r-gstat` 在本 UCRT 环境下加载即报
`Mingw-w64 runtime failure: 32 bit pseudo relocation ... out of range`，
重装无效。技能设计里 gstat 为可选依赖，脚本用 `requireNamespace()` 探测，
不可用时打印 `gstat/sp not installed, semivariogram skipped` 并继续，
因此 Moran's I 正常、半变异函数跳过。这是设计内的降级路径，不是崩溃。

## 5. 源谱还原度验证

```bash
Rscript scripts/validate_recovery.R \
  --profiles results/tables/apportion_pmf_profiles.csv \
  --g results/tables/apportion_pmf_contributions.csv \
  --truth data/demo/truth_profiles.csv
```

```
         true_source matched_factor profile_r
  S1_parent_material        Factor2    0.8375
       S2_agri_input        Factor3    0.9993
 S3_industry_traffic        Factor1    0.8407

Verdict: PASS - criterion: every true source recovered with r >= 0.8
         and one-to-one matching
```

## 6. 产出清单

- `results/tables/` — 17 张 CSV
- `results/figures/` — 8 张 PDF（矢量）
- `results/figures_png/` — 8 张 PNG（供网页引用，pymupdf 150 dpi 转换）
- `results/00_workflow_summary.md` — 工作流摘要
- `results/sessionInfo.txt` — R 会话环境快照
- `analysis/` — 报告网页与其图表副本

## 7. 结果中的两个必须注意之处

1. **APCS-MLR 失效**：出现 Cd APCS2 = −420.5%、Hg APCS1 = −260.0% 等大幅负贡献。
   贡献率为负无物理意义，根因是三源元素谱高度共线（Cd-Cu r=0.95、Hg-Pb r=0.94）。
   技术判断：本数据集以 PMF 为准，APCS-MLR 仅作失败对照记录，**不做「双模型互验」表述**。
2. **RI 偏高**：RI 均值 943.0，全部样点「较高」以上。因基于全量计算、未考虑化学形态与
   生物有效性，通常高估风险，报告中已声明。
