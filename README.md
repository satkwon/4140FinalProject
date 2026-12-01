# Econ 4140 Final Project: Econometrics Game (International Stroke Trial)

Does assigning aspirin to acute stroke patients reduce death or dependence at six months, and who benefits most or least? This project uses the International Stroke Trial (IST), a randomized controlled trial of about 20,000 patients, to answer three questions (see [`docs/assignment_prompt_FA26.pdf`](docs/assignment_prompt_FA26.pdf)):

1. **Average effect:** What is the overall causal effect of aspirin on death or dependence at six months?
2. **Subgroups:** Which observable subgroups (age, sex, atrial fibrillation, stroke subtype, consciousness, region) benefit most or least?
3. **Prognosis index:** Can a baseline-risk index identify patients who benefit less (or more) from aspirin?

## Repository layout

```
.
├── code/
│   ├── 01_clean_data.R          # Step 1: dedupe, recode, build covariates and control sets
│   ├── 02_regression_adjustment.R # Step 2: DIM, CRA and IRA across control sets
│   ├── 03_balance.R             # Step 3: covariate balance (standardized mean differences)
│   ├── 04_ipw_dml.R             # Step 4: IPW and DML (AIPW), by hand and with DoubleML
│   ├── 05_subgroups.R           # Step 5: subgroup ATEs from the AIPW scores
│   └── 06_prognosis.R           # Step 6: cross-fit prognosis index and effects by fifth
├── data/
│   ├── raw/ist_data.csv         # Original course dataset (do not edit)
│   └── processed/ist_clean2.csv # Output of code/01_clean_data.R
├── docs/
│   └── assignment_prompt_FA26.pdf
├── output/
│   ├── figures/                 # Generated plots (git-ignored)
│   └── tables/                  # Generated tables (git-ignored)
├── presentation/
│   ├── deck/                    # Slide sources (deck.json, deck.css, slides/*.html)
│   ├── build.py                 # Stitches the earlier HTML deck into slides.html
│   ├── make_subgroup_figure.py  # Draws the subgroup forest plot (SVG) into its slide
│   ├── make_pptx_charts.py      # Draws the charts in the PowerPoint deck (pptx_charts/)
│   ├── Does Aspirin Help After a Stroke, and for Whom.pptx  # Final presentation deck
│   ├── slides.html              # Earlier HTML deck (superseded by the .pptx)
│   └── pptx_charts/             # Charts used in the .pptx deck
└── reports/
    └── progress_report.md       # Running write-up of methods and results
```

## How to run

Run all scripts from the repository root:

```sh
Rscript code/01_clean_data.R            # data/raw -> data/processed/ist_clean2.csv
Rscript code/02_regression_adjustment.R # -> output/tables/regression_adjustment.{csv,md}
Rscript code/03_balance.R               # -> output/tables/balance.csv, balance_joint.csv (joint balance test)
Rscript code/04_ipw_dml.R               # -> output/tables/ipw_dml.{csv,md}, output/aipw_scores.rds, 3 figures (~12 min)
Rscript code/05_subgroups.R             # -> output/tables/subgroups.{csv,md}, output/figures/subgroups.png
Rscript code/06_prognosis.R             # -> output/tables/prognosis{,_tests}.csv, prognosis.md (~1 min)
python3 presentation/make_pptx_charts.py      # -> presentation/pptx_charts/*.png, the charts in the .pptx deck
python3 presentation/make_subgroup_figure.py  # redraws the forest plot on the subgroup slide
```

Step 2 needs the `sandwich` package. Step 4 needs `glmnet`, `ranger`, `xgboost`, `DoubleML`, `mlr3`, `mlr3learners` and `data.table`. The cleaning step uses base R only. Run `QUICK=1 Rscript code/04_ipw_dml.R` for a one-minute smoke test of Step 4.

## Key definitions

| Role | Variable |
|---|---|
| Treatment `D` | `RXASP == "Y"` (aspirin assigned) |
| Primary outcome | Death or dependence at 6 months: `OCCODE ∈ {1, 2}` |
| Sensitivity outcome | Death only: `OCCODE == 1` |
| Control set 1 (12 cols) | Age, sex, systolic BP, atrial fibrillation, consciousness, stroke subtype |
| Control set 2 (18 cols) | Set 1 + delay, symptoms on waking, prior aspirin, CT status |
| Control set 3 (42 cols) | Set 2 + neurological deficit indicators (`RDEF1–8`, Y/C) + region |

Identification comes from randomization, and the estimand is the intention-to-treat effect. See [`reports/progress_report.md`](reports/progress_report.md) for the full identification strategy and estimation plan.

## Status

- [x] Data cleaning and randomization balance check
- [x] Difference-in-means baseline (−1.6 pts, SE 0.7, on death or dependence)
- [x] Regression adjustment (CRA and IRA) across control sets
- [x] IPW and DML/AIPW (four learners, by hand and with DoubleML)
- [x] Subgroup heterogeneity analysis (AIPW scores, equality tests, Holm adjustment)
- [x] Prognosis index (cross-fit scoring to avoid endogenous stratification)
- [ ] Figures and final report
