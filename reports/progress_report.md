# IST Project – Progress Report (Step 1: data setup)

data cleaned, randomization checked, no ML estimation yet

## What we did
1. Loaded `ist_data.csv`
2.  Contains 18,304 rows, 22 columns. However, some patients show possible duplicates so we counted them out in the data cleaning step. After we had 18,301 patients with no missing values.
3. Variable Definition:
   - **Treatment D** = `RXASP` (Y = 1). 9,148 aspirin vs 9,153 control after removing duplicates.
   - **Primary outcome** = death or dependence at 6 months (`OCCODE` ∈ {1,2}). Sensitivity outcome = death only (`OCCODE` = 1).
   - **Covariates**: Y/N variables recoded to 0/1; `RDEF1–RDEF8` split into "Y" and "can't assess (C)" indicators; `RCONSC`, `STYPE`, `REGION` one-hot encoded; `AGE`, `RDELAY`, `RSBP` kept continuous.

## Randomization check

Largest standardized mean difference across 42 covariate columns: 0.021

Which is consistent with random assignment. Identification rests on the trial design from RCT. The International Stroke Trial randomly assigned patients to aspirin or no aspirin (`RXASP`). Assignment is therefore independent of potential outcomes, so the control group is a valid counterfactual for the aspirin group. Our data do not document the randomization mechanism (the IST may have used minimization on prognostic factors), so we assume assignment is as good as random given the baseline covariates, (Y(1), Y(0)) ⟂ D | X, adjust for them, and estimate the propensity score.


## Preliminary effect

Difference-in-means only, and not yet our main estimate.

| Outcome | Control | Aspirin | Difference |
|---|---|---|---|
| Death or dependence | 63.8% | 62.2% | −1.6 pts (SE 0.7) |
| Death only | 22.6% | 21.4% | −1.2 pts |

Negative = aspirin lowers the bad-outcome rate. This is an intention-to-treat effect of assignment.

## Identification strategy
- **Source of identification: randomization.** The International Stroke Trial randomly assigned patients to aspirin or no aspirin (`RXASP`). Assignment is therefore independent of potential outcomes, so the control group is a valid counterfactual for the aspirin group. Because our data do not document how patients were randomized (the IST may have used minimization, which makes assignment depend on prognostic factors), we do not treat the propensity score as known. We assume (Y(1), Y(0)) ⟂ D | X, adjust for the baseline covariates, and estimate the propensity score.
- **Estimand: intention-to-treat (ITT).** We estimate the effect of *being assigned* aspirin on death or dependence at six months, not the effect of actually taking it. Some assigned patients may not have taken aspirin, and some controls may have received it outside the trial (`RASP3` records aspirin before randomization only), so the ITT effect is the policy-relevant "offer" effect and is likely a conservative measure of the biological effect.
- **Baseline estimator:** Our baseline estimator is the difference in means: the share of patients dead or dependent in the aspirin group minus the share in the control group, with heteroskedasticity-robust standard errors. Under randomization this is an unbiased estimate of the average treatment effect. Its limitation is precision. The effect of aspirin is likely small relative to the variation in outcomes, so we use covariates to reduce the standard error.
- **Main Regression Estimator**: Our main regression estimator is interactive regression adjustment (IRA). We regress the outcome on treatment, the demeaned covariates, and interactions between treatment and the demeaned covariates. The coefficient on treatment is our estimate of the average treatment effect. We use IRA rather than classic regression adjustment (CRA), which adds the covariates without interactions. CRA only reliably improves precision when the treatment effect is the same for every patient, and it can be less precise than the difference in means otherwise.
The IRA will do strictly the same as or better than the simple diff in means. 
The interaction terms also show how the effect varies with patient characteristics. A joint test that all interactions are zero tests whether the effect varies with the covariates at all. Categorical variables enter as dummy variables, and all standard errors are robust.

## Data issue

| "Can't assess" (C) common for `RDEF5–RDEF7` | Kept as its own indicator for each deficit variable (Y and C vs. N). |


## Controls

- Control sets (nested): Set 1 = age, sex, systolic BP, atrial fibrillation, consciousness, stroke subtype (12 columns). Set 2 = Set 1 + delay, symptoms on waking, recent aspirin, CT status (18). Set 3 = Set 2 + deficit indicators + region (42).

We estimate the treatment effect under four pre-specified control sets: none (difference in means); Set 1, a core set of strong prognostic variables (age, sex, systolic BP, atrial fibrillation, consciousness, stroke subtype); Set 2, adding delay to randomization, symptoms on waking, recent aspirin use and CT status; and Set 3, adding the neurological deficit indicators and region. For Sets 1 to 3 we report both CRA and IRA, and the same sets are used for the ML estimators. Because treatment is randomized, we expect the point estimates to be stable across specifications, with standard errors shrinking as controls are added.

## DB ML Plan

 With 20 covariates, the number of possible interactions and functional forms is too large to specify by hand. To handle this, we use augmented inverse propensity weighting (AIPW), a doubly robust estimator that combines outcome regressions with the propensity score. We estimate it using double/debiased machine learning (DML) through the DoubleML package in R. We also report inverse propensity weighting (IPW) using an estimated propensity score from a logit of treatment on the covariates. 


## Prognosis Plan

 We can construct a prognosis index with each patient's predicted probability of being dead or dependent at six months without aspirin. We can estimate it using logit and split it into however many folds so we can measure prognosis without treatment.

 The main risk in this procedure is endogenous stratification. If the prognosis model is estimated on the control patients and then used to score those same patients, each patient's predicted risk partly reflects their own realized outcome.

