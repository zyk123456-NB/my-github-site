---
name: microeco-amplicon-analysis
description: Drives complete 16S/ITS amplicon (ASV/OTU) analysis in R with the microeco package, using the locally cloned official microeco bookdown tutorial as the single source of truth. Use when the user asks to analyze a feature table with microeco, build a microtable object, do preprocessing/filtering/normalization, alpha or beta diversity, differential abundance tests, environmental factor analysis, function prediction, network analysis, or turn such outputs into written research conclusions.
agent_created: true
---

# microeco amplicon analysis workflow

Use the official microeco tutorial (cloned locally as bookdown source) as the authority for every class, method and parameter. The workflow covers data loading, preprocessing, exploration and visualization, statistical testing, and conversion of results into conclusions.

## Non-negotiable rules

1. **Never invent functions or parameters.** Before writing any microeco call, confirm it exists in the local Rmd sources. Search first:
   ```bash
   grep -n "cal_diff" C:/Users/admin/.workbuddy/references/microeco_tutorial/04-Diversity-based_class.Rmd
   grep -rn 'trans_diff\$new' C:/Users/admin/.workbuddy/references/microeco_tutorial/
   ```
2. **Copy the call form that actually appears in the tutorial** (argument names and shapes). If an argument is not documented, run `?microtable` / `?trans_diff` in R or drop the argument — do not guess.
3. **Never assume result column names.** Print `colnames(obj$res_diff)`, `colnames(mt$alpha_diversity)`, `colnames(obj$res_manova)` before referencing columns.
4. **Report missing packages instead of silently skipping a step.** The tutorial lists which optional package each function needs in `prerequisite_packages.tsv`.
5. **Record every analytical choice** (seed, rarefaction depth, test method, correction) and save `sessionInfo()` with the results.

## Documentation locations

| Purpose | Path |
|---|---|
| Canonical clone (stable, user-level) | `C:/Users/admin/.workbuddy/references/microeco_tutorial/` |
| Same files inside a project workspace | `<workspace>/reference/microeco_tutorial/` (junction to the path above) |
| Chapter index, online URLs, search recipes | `references/01-doc-index.md` |
| Verified class/method/parameter map | `references/02-api-map.md` |
| Copy-paste stage recipes | `references/03-recipes.md` |
| Turning outputs into conclusions | `references/04-conclusions.md` |

If the canonical clone is missing, re-create it before doing anything else:

```bash
git clone --depth 1 https://github.com/ChiLiubio/microeco_tutorial.git C:/Users/admin/.workbuddy/references/microeco_tutorial
```

## Environment baseline (verified on this machine, 2026-12)

| Item | Value |
|---|---|
| R | 4.6.1, `C:/Program Files/R/R-4.6.1/bin/Rscript.exe` (may not be on PATH — call by full path) |
| User library | `C:/Users/admin/AppData/Local/R/win-library/4.6` |
| Installed | microeco **2.5.0**, file2meco, ggpubr, GUniFrac, FSA, agricolae, picante, seqinr, rcompanion, pdftools |
| Verified run | `--stage all` on `data(dataset)`: 90 samples, 404 features, rarefied to 932, figures and CSVs written without error |

Optional-package mapping that actually bites:

- `cal_diff(method = "KW_dunn")` → **FSA**
- `plot_diff_abund()` letter display → **rcompanion**
- `save_table()` when representative sequences exist → **seqinr**
- `file2meco` import → **rhdf5** (Bioconductor: `BiocManager::install("rhdf5")`)
- `cal_alphadiv(PD = TRUE)` → **picante**; `cal_betadiv(unifrac = TRUE)` → **GUniFrac**
- `plot_alpha(plot_type = "ggboxplot")` → **ggpubr**

## Workflow stages

| Stage | Goal | Core calls (all documented) | Tutorial chapter |
|---|---|---|---|
| 0 | Environment check | `scripts/check_env.R` | `01-intro.Rmd` |
| 1 | Build the object | `file2meco::qiime2meco()`, `phyloseq2meco()`, `microtable$new()`, `tidy_taxonomy()`, `$filter_pollution()` | `02-basic_class.Rmd`, `08-file2meco.Rmd` |
| 2 | Clean and normalize | `$tidy_dataset()`, `$filter_taxa()`, `$rarefy_samples()`, `trans_norm$new()$norm()` | `02-basic_class.Rmd`, `03-Composition-based_class.Rmd` |
| 3 | Explore and visualize | `trans_abund$new()`, `trans_alpha$new()`, `trans_beta$new()` plus their `plot_*` methods | `03-`, `04-` chapters |
| 4 | Test and model | `trans_diff$new()`, `trans_env$new()`, `trans_classifier$new()`, `trans_network$new()`, `trans_func$new()` | `05-`, `06-`, `07-` chapters |
| 5 | Conclude and report | `references/04-conclusions.md` plus saved tables and figures | `10-Notes.Rmd` |

Run stages through the bundled script rather than pasting ad-hoc code:

```bash
Rscript scripts/run_workflow.R --stage all --outdir results --group Group
Rscript scripts/run_workflow.R --stage explore --otu otu.csv --sample meta.csv --tax tax.csv --group Treatment
```

`--stage` accepts `preprocess`, `explore`, `test`, `all`. With no `--otu`, the script runs on the package example dataset so the pipeline can be smoke-tested end to end.

## Operating procedure

1. Run `scripts/check_env.R`; confirm R version, `microeco` version, optional packages, and that the doc path resolves.
2. Inspect the user's input files: feature table rows = features, columns = sample IDs, and `sample_table` rownames must equal those sample IDs. Verify before building the object.
3. Build the object, then print sample/feature counts and `range(mt$sample_sums())` before and after every filtering or rarefaction step.
4. Normalize deliberately: rarefy when comparing diversity; use `trans_norm` CLR/RCLR/CSS/TMM for differential analysis of ASVs; state which was used and why.
5. Explore before testing — bar/heatmap/alpha/beta plots first, then pick a test consistent with the design (two groups vs multi-group, paired or not, covariates).
6. Run at least two differential methods when the claim is important and report agreement/disagreement; the tutorial itself notes different models give inconsistent results.
7. Write conclusions only from printed result tables, attaching effect size, p value and group direction to each statement.

## Verification checklist

- Object contains the expected sample count; no sample silently dropped by name mismatch.
- `tidy_taxonomy` run before any taxonomy-based abundance or biomarker analysis.
- Rarefaction depth ≤ minimum sample depth, and recorded in the output.
- Each statistical test reports method, group variable, p value and multiple-testing correction.
- Figures and tables written to disk with matching names.
- `sessionInfo()` and package versions saved alongside the results.

## Known pitfalls

- Use `clone(mt)` for backups; direct assignment shares the R6 object and mutates the original.
- After editing `$sample_table`, `$tax_table` or `$otu_table` manually, call `$tidy_dataset()`; the class cannot detect external edits.
- `$new(auto_tidy = TRUE)` only tidies at construction time.
- `trans_abund` drops unclassified taxa (`p__`, `g__`) by default; keep them deliberately if the unknown fraction matters.
- `plot_*` functions return ggplot objects, so they cannot continue a pipeline chain.
- From microeco 2.5.0, `replace` defaults to `FALSE` (classical rarefaction without replacement).
- Relative abundance is compositional; a rising proportion does not imply absolute growth.
