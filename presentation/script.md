# Presentation script and Q&A prep

Covers everything in the project so far: data cleaning (`code/01_clean_data.R`), regression adjustment (`code/02_regression_adjustment.R`), balance (`code/03_balance.R`), and slides 1 to 5 in `presentation/slides.pdf`. The plans for subgroups, DML and the prognosis index are included as plans, since they are not run yet.

- **Part 1:** talk track, slide by slide (about 12 minutes)
- **Part 2:** decision log: every choice, why we made it, and whether it matters
- **Part 3:** anticipated questions with answers
- **Part 4:** numbers cheat sheet
- **Part 5:** weak spots to be upfront about

---

## Part 1: Talk track

Suggested timing: slide 1 (0:30), slide 2 (1:30), slide 3 (2:30), slide 4 (2:00), slide 5 (3:00), next steps (2:00). About 11.5 minutes, leaving room for questions.

### Slide 1: Title (0:30)

> We're Nathan Kwon and Jisung Choo. Our project asks whether aspirin helps patients after an acute stroke, and, more importantly, whether some patients benefit more than others. We use the International Stroke Trial. Today we'll walk through our data decisions, our identification strategy, our first estimates of the average effect, and our plan for the heterogeneity questions.

### Slide 2: Research questions and data (1:30)

> Aspirin is a standard treatment after stroke, but it also raises the risk of serious bleeding. So even if it helps on average, the net benefit could differ across patients. Earlier work hinted that patients with a poor initial prognosis benefit less, but the subgroup comparisons were inconclusive.
>
> That gives us three questions. First, the average effect: does assigning aspirin lower the risk of being dead or dependent at six months? Second, subgroups: which patients benefit most and least? Third, can we build a prognosis index that tells clinicians who is likely to benefit less?
>
> Our data come from the International Stroke Trial, one of the largest randomized trials in acute stroke: more than 400 hospitals in 36 countries, with patients randomized within 48 hours of symptom onset. After cleaning we have 18,301 patients, almost exactly split between aspirin and control. The outcome is common: about 64% of control patients were dead or dependent at six months. That matters because even a one or two point reduction affects a lot of people.

**Key numbers:** 18,301 patients; 9,148 aspirin vs 9,153 control; 63.8% bad outcome in control.

### Slide 3: Variable definitions and cleaning decisions (2:30)

> On the left are our variable definitions. Treatment is assignment to aspirin, the RXASP variable. The primary outcome is death or dependence at six months: OCCODE equal to 1 (dead) or 2 (dependent). We use death alone as a sensitivity outcome because it's objective and can't be misclassified. We have 20 baseline covariates, all measured before randomization, which become 42 columns once categorical variables are expanded.
>
> On the right are our cleaning decisions.
>
> First, we found 3 exact duplicate rows. Every one of the 22 variables is identical, including continuous variables like age, blood pressure and hours since onset, and one pair sits in back-to-back rows. We treat these as data-entry duplicates and keep the first copy. All three are in the control arm, and dropping them moves the estimate by a thousandth of a percentage point, so this decision doesn't drive anything.
>
> Second, one patient is recorded with an infarct visible on CT but also "no CT before randomization." That's logically impossible, so we recode CT to "done," since a visible infarct on a CT scan is the more specific piece of information.
>
> Third, the eight neurological deficit variables have a "can't assess" category, and it's common: 21% for RDEF5 and 18% for RDEF6. Assessment usually fails because the patient's condition prevents it, so "can't assess" itself carries information about severity. We keep it as its own indicator rather than treating it as missing or dropping those patients.
>
> Finally, consciousness, stroke subtype, CT status and region enter as dummy variables, and age, delay and blood pressure stay continuous. After cleaning there are no missing values.

### Slide 4: Randomization identifies the intention-to-treat effect (2:00)

> Our identification strategy is the trial's randomization. Because aspirin was randomly assigned, assignment is independent of potential outcomes, so the control arm tells us what would have happened to the aspirin arm without aspirin. We don't need any unconfoundedness assumption beyond the design.
>
> The estimand is the intention-to-treat effect, the effect of being assigned aspirin. Our data don't record whether patients actually took it after assignment, so we can't estimate the effect of taking it. If some assigned patients didn't take aspirin, or some controls did, the ITT effect understates the effect of actually taking it. ITT is also the policy-relevant effect of a decision to offer aspirin.
>
> The table checks that randomization worked in this sample. It shows the mean of each key covariate by arm and the standardized mean difference: the difference in means divided by the pooled standard deviation. The usual red flag is 0.1. Across all 42 covariate columns, the largest is 0.021, for atrial fibrillation. The arms look the same before treatment.

### Slide 5: Regression adjustment (3:00)

> Column 1 is the simple difference in means: aspirin lowers the probability of death or dependence by 1.62 percentage points, with a robust standard error of 0.71. That's statistically significant, and it's already an unbiased estimate because of randomization.
>
> So why add controls? Not to remove bias, but to gain precision. Covariates like age and consciousness explain a lot of the variation in outcomes. Controlling for them removes that noise, and the standard error falls from 0.71 to between 0.62 and 0.64, a 10 to 13% reduction.
>
> We use two kinds of regression adjustment. CRA, the even columns, regresses the outcome on treatment and the controls. It forces a single slope on each covariate in both arms, which implicitly assumes the treatment effect is the same for everyone. Freedman (2008) showed that when effects are heterogeneous, CRA can actually be less precise than the difference in means.
>
> IRA, the odd columns from 3 to 7, is our main estimator, following Lin (2013). We also interact treatment with the demeaned covariates. That's equivalent to fitting a separate regression in each arm. Demeaning makes the coefficient on treatment the average treatment effect, and with robust standard errors IRA is asymptotically never less precise than the difference in means.
>
> Two takeaways. First, the estimate is stable, between −1.5 and −1.7 points, whether we use no controls or 38. That's what randomization predicts. Second, CRA and IRA give essentially identical answers, and the joint tests that all interactions are zero don't reject at 5%: p is 0.26, 0.61 and 0.07. So we don't see the effect varying linearly with these covariates. That's not the end of the heterogeneity question, which is what the rest of the project is about. In the footnote, death alone shows a similar reduction of about 1.2 to 1.3 points.

**If asked to translate:** 1.6 points means treating about 60 patients with aspirin prevents one death or dependence at six months (1 / 0.0162 ≈ 62). Relative to the 63.8% baseline, it's a 2.5% relative reduction.

### Next steps (2:00, said over a closing slide or the last slide)

> Here's what comes next.
>
> For robustness to functional form and to machine learning methods, we'll estimate the average effect with double/debiased machine learning, using the AIPW score with cross-fitting and comparing learners such as lasso, random forests and boosting. We'll use the DoubleML package, and we're also writing the cross-fitting estimator by hand. We'll also report IPW as a check.
>
> For subgroups, we'll estimate the effect within pre-specified groups (age, sex, atrial fibrillation, stroke subtype, consciousness and region) and test whether the effects differ, rather than just pointing at whichever subgroup looks different.
>
> For the prognosis index, we'll predict each patient's probability of a bad outcome without aspirin from a model fit on control patients, then estimate the aspirin effect within prognosis groups. The key statistical issue is endogenous stratification: if a control patient's own outcome is used to fit the model that scores them, the groups are biased. We avoid that by making sure no patient is scored by a model trained on their own outcome, using cross-fitting or leave-one-out, following Abadie, Chingos and West (2018).

---

## Part 2: Decision log

| Decision | What we did | Why | Alternative | Does it matter? |
|---|---|---|---|---|
| Treatment | `D = 1` if `RXASP == "Y"` | Randomized assignment, so it identifies an ITT effect | Actual aspirin use (not in the data) | Defines the estimand |
| Primary outcome | `OCCODE ∈ {1, 2}` (dead or dependent at 6 months) | Prompt's suggested outcome; clinically standard composite | Ordinal 4-level outcome; recovered vs not | Defines the estimand |
| Sensitivity outcome | `OCCODE == 1` (dead) | Objective; immune to misclassifying dependence | — | Same direction: −1.2 to −1.3 pp |
| Duplicates | Dropped 3 exact duplicate rows | Identical on all 22 variables including continuous ones; one pair adjacent; data-entry error is the likely cause | Keep them | No: estimate changes from −1.617 to −1.616 |
| Impossible CT record | 1 row with `RVISINF = Y` and `RCT = N` → `RCT = Y` | Infarct visible on CT implies a CT was done | Drop the row; set `RVISINF = N` | No: 1 of 18,301 rows |
| "Can't assess" (C) in `RDEF1–8` | Separate indicator for Y and for C, with N as baseline | C is common (up to 21%) and signals severity; in an RCT the missing-indicator approach for baseline covariates doesn't bias the treatment effect | Treat C as missing and drop or impute | Keeps all patients; adds precision |
| CT variables | Combined `RCT` and `RVISINF` into 3-level `CT_status` (no CT / CT, no infarct / CT, infarct) | `RVISINF` is only meaningful if CT was done | Two separate dummies | Cleaner coding; same information |
| Categorical coding | One-hot dummies; most common level as baseline in regressions (alert, PACS, CT without infarct, Europe) | Avoids collinearity with the intercept; "vs typical patient" reading | Any other baseline | No effect on the treatment coefficient |
| Continuous covariates | Age, delay, systolic BP entered linearly | Simple, transparent baseline | Splines, polynomials | DML will allow flexible forms |
| Control sets | Nested, pre-specified: Set 1 (10 regressors), Set 2 (15), Set 3 (38) | Shows robustness to adding controls without a specification search | Pick one set | Estimates −1.53 to −1.72 |
| Main estimator | IRA (Lin 2013) | Asymptotically never less precise than DIM; valid under heterogeneous effects; interactions show heterogeneity | CRA; DIM | CRA ≈ IRA here |
| Model for binary outcome | Linear probability model (OLS) | Coefficient on D is the risk difference, the clinically interpretable ATE; consistent under randomization even if the linear model is wrong | Logit/probit (odds ratios, non-collapsible) | Keeps a single, clear estimand |
| Standard errors | HC2 robust | For the DIM regression HC2 equals the Neyman variance estimator; Lin (2013) recommends it | HC1, HC3, classical | Differences are tiny at n = 18,301 |
| Clustering | None | Randomization was at the patient level, and the data have no hospital ID | Cluster by hospital or region | Not needed for an individually randomized design |
| Balance metric | Standardized mean difference, 0.1 threshold | Measures magnitude, not significance; t-tests in a large RCT flag trivial differences | t-tests, joint F-test | Max 0.021 |
| Estimand | ITT | Compliance after assignment not observed | Treatment-on-treated / LATE (needs compliance data) | ITT is conservative for the effect of taking aspirin |

### Variable glossary

| Variable | Meaning |
|---|---|
| `RXASP` | Assigned to aspirin (Y/N), the treatment |
| `OCCODE` | Six-month outcome: 1 dead, 2 dependent, 3 not recovered, 4 recovered |
| `RDELAY` | Hours from symptom onset to randomization |
| `RCONSC` | Consciousness: F fully alert, D drowsy, U unconscious |
| `SEX`, `AGE` | Sex, age in years |
| `RSLEEP` | Symptoms noticed on waking |
| `RATRIAL` | Atrial fibrillation |
| `RCT`, `RVISINF` | CT before randomization; infarct visible on CT |
| `RASP3` | Aspirin within 3 days before randomization |
| `RSBP` | Systolic blood pressure (mmHg) |
| `RDEF1–8` | Neurological deficits (Y / N / C = can't assess) |
| `STYPE` | Stroke subtype: TACS, PACS, LACS, POCS, OTH |
| `REGION` | World region of the hospital |

---

## Part 3: Anticipated questions

### Data and cleaning

**How do you know the 3 duplicates aren't different patients with the same characteristics?**
We can't be certain, but they match on all 22 variables, including three continuous ones (age, blood pressure, hours since onset), and one pair is in consecutive rows, which points to data entry. More importantly, it doesn't matter: all three are control patients, and the estimate is −1.617 with them and −1.616 without.

**Why recode the CT record instead of dropping it?**
"Infarct visible on CT" can only be true if a CT was done, so the "no CT" entry is the likely error. It's one patient out of 18,301, so any reasonable choice gives the same answer.

**Why keep "can't assess" as a category instead of treating it as missing?**
It's common (21% for RDEF5) and not random. Deficits usually can't be assessed because the patient is too impaired, so "can't assess" predicts outcomes. In an RCT, covariates only add precision, and coding missingness as its own indicator is valid for baseline covariates: it can't bias the treatment effect because the covariates are independent of treatment.

**Why death or dependence rather than another outcome?**
It's the prompt's suggested primary outcome and the standard composite in stroke trials: it captures both mortality and loss of independence, which is what patients care about. We check death alone because it's objective.

**Why is "not recovered" (OCCODE 3) not counted as a bad outcome?**
Those patients are alive and independent, though not fully recovered. We follow the standard definition. An ordinal analysis over all four categories would be a reasonable extension.

**Your data have 18,304 rows but the trial enrolled nearly 20,000. Is that a selection problem?**
We were given part of the IST dataset, so some patients are not in our extract, possibly those without six-month follow-up. If missingness were related to treatment, it could bias the estimate. What we can check is balance in the sample we have, and it's excellent (max SMD 0.021), which is consistent with the missing patients being unrelated to treatment. That doesn't prove it, so we'd flag it as a limitation.

### Identification

**What exactly is your identifying assumption?**
Random assignment: (Y(1), Y(0)) ⟂ D. It holds by design. We also assume SUTVA: one patient's assignment doesn't affect another patient's outcome, which is reasonable for an individual drug treatment.

**Why ITT and not the effect of actually taking aspirin?**
We don't observe adherence after assignment. `RASP3` is aspirin before randomization, not compliance. Estimating the effect of taking aspirin would need compliance data, for example to use assignment as an instrument. ITT is also the effect of the policy decision a clinician actually makes, offering aspirin.

**If treatment is randomized, why check balance at all?**
Randomization guarantees balance in expectation, not in every sample. The check confirms the randomization was carried out correctly and that the data we were given weren't selected in a way that broke it.

**Why standardized differences rather than t-tests?**
With 18,000 patients, t-tests flag differences too small to matter. And in an RCT the null of no difference is true by design, so a rejection is a false positive. SMDs measure whether a difference is large enough to matter. A joint F-test from regressing D on all covariates would be an easy addition if wanted.

**The IST also randomized heparin. Does that affect your aspirin estimate?**
To our knowledge the full IST had a factorial design with heparin randomized as well; heparin assignment is not in our extract. Because heparin was randomized independently of aspirin, it is balanced across our aspirin arms. Our ITT estimate is the effect of aspirin averaged over the trial's heparin mix. It wouldn't identify an aspirin × heparin interaction. (Confirm the design details in the original 1997 IST paper before stating this firmly.)

**Was the trial blinded? Could that bias the dependence outcome?**
To our understanding the IST did not use a placebo (check the original paper). If outcome assessment knew the treatment, a subjective outcome like dependence could be affected. Death is objective, and the death-only estimate points the same way, which is reassuring.

### Estimation

**Why adjust at all if the difference in means is unbiased?**
Precision. Covariates that predict the outcome soak up residual variance, and the standard error falls 10 to 13%. Adjustment also corrects for small chance imbalances.

**What's the difference between CRA and IRA?**
CRA: Y = α + τD + X′β + ε. One slope per covariate for both arms, which implicitly assumes a common treatment effect. IRA: Y = α + τD + X̃′β + D·X̃′γ, where X̃ is X minus its sample mean. Separate slopes per arm, equivalent to fitting a regression in each arm and averaging predicted differences over the whole sample.

**Why demean the covariates in IRA?**
With interactions, the coefficient on D is the effect at X̃ = 0. Demeaning puts X̃ = 0 at the sample average, so τ is the average treatment effect. Without demeaning, τ would be the effect for a patient with age 0 and blood pressure 0.

**Why is IRA better than CRA?**
Freedman (2008) showed that under heterogeneous effects CRA can be less precise than the difference in means and has a small finite-sample bias. Lin (2013) showed that IRA with robust standard errors is asymptotically never less precise than the difference in means, whether effects are heterogeneous or not.

**Then why are CRA and IRA identical in your table?**
Two reasons. The arms are almost exactly equal in size (9,148 vs 9,153), and Lin shows that with equal arms CRA's precision problem largely disappears. And the interactions are small, as the joint tests show.

**Isn't the IRA standard error wrong because you estimated the covariate means?**
The robust standard error treats the sample means as fixed. Lin (2013) shows the sandwich estimator is still consistent or conservative for IRA, so inference is valid.

**Why a linear probability model for a binary outcome?**
We want the risk difference, the change in probability, which is the clinically interpretable average effect. Under randomization, OLS on D alone is exactly the difference in means, and the adjusted estimators are consistent for the ATE even if the linear model is wrong. Regression is just a tool for precision here, not a model we need to be true. Predicted probabilities outside 0 to 1 don't matter because we only interpret the treatment coefficient.

**Why not logit?**
A logit gives an odds ratio, and odds ratios are non-collapsible: the adjusted odds ratio is a different estimand from the unadjusted one even with perfect balance. That would make the comparison across columns misleading. Average marginal effects from a logit would be an alternative for the same risk difference.

**Why HC2?**
For the regression of Y on D alone, HC2 exactly reproduces the Neyman variance estimator for a randomized experiment, and Lin (2013) recommends it for regression adjustment. With 18,301 observations, HC1, HC2 and HC3 give essentially the same answer.

**Why not cluster standard errors by hospital?**
Clustering is needed when treatment is assigned in clusters. Here assignment was at the patient level, so design-based inference doesn't require it (Abadie, Athey, Imbens and Wooldridge 2023). Our extract also has no hospital ID.

**Why do the counts say 10, 15 and 38 controls when your report says 12, 18 and 42 columns?**
Each categorical variable drops one baseline level to avoid collinearity with the intercept: consciousness, stroke subtype, CT status and region. That removes 2, 3 and 4 columns from the three sets.

**Aren't 38 controls plus 38 interactions too many?**
That's 77 parameters for 18,301 patients, about 238 observations per parameter, well within the range where Lin's asymptotics apply. The standard error falls rather than rises, which is the practical check.

**Why does the estimate move from −1.72 (Set 2) to −1.53 (Set 3)?**
The change is 0.2 points against a standard error of about 0.6, so it's well within noise. Adjustment corrects small chance imbalances, and different sets correct slightly different ones. For example, the aspirin arm has slightly more atrial fibrillation (17.6% vs 16.8%), a risk factor, so adjusting for it makes aspirin look slightly better.

**Why pre-specify nested control sets?**
To avoid a specification search. We commit to the sets before looking at results and report all of them, so nobody can say we picked the specification with the best p-value.

**The interaction test in Set 3 has p = 0.07. Isn't that close to evidence of heterogeneity?**
It's suggestive at most. It jointly tests 38 interactions, it's one of several tests we ran, and the Set 1 and Set 2 tests show nothing (p = 0.26, 0.61). It's also limited to linear heterogeneity in these covariates. That's exactly why we're doing the subgroup analysis, DML and the prognosis index carefully rather than reading it off this test.

### Interpretation

**Is 1.6 percentage points clinically meaningful?**
It's a small relative reduction (about 2.5%), but the outcome is common and aspirin is cheap. Treating about 60 patients prevents one death or dependence at six months. Multiplied over the number of strokes each year, that's large.

**Does aspirin's bleeding risk show up in this estimate?**
Yes. The ITT effect is a net effect: any harm from bleeding is already included in the six-month outcome. A positive net benefit means the benefits outweigh the bleeding harms on average.

**Does "patients with a poor prognosis benefit less" mean on the absolute or the relative scale?**
It matters. If aspirin had the same relative effect for everyone, high-risk patients would gain more in absolute terms simply because their baseline risk is higher. We'll report effects on the absolute (risk difference) scale, which is what matters for a treatment decision, and be explicit about the scale when interpreting the prognosis results.

### Heterogeneity and next steps (planned)

**How will you avoid finding false subgroup effects?**
Pre-specify the subgroups (age group, sex, atrial fibrillation, stroke subtype, alert vs not, region), report all of them, test whether effects differ across groups rather than whether each is individually significant, and adjust for multiple testing (for example Holm). A subgroup looking significant while another doesn't is not evidence of a difference.

**Do you have the power to detect heterogeneity?**
Limited, and it's worth saying upfront. The overall effect has a standard error of about 0.64. Comparing two halves of the sample, the standard error of the difference is about 1.3, so a real difference would need to be about 3.6 points to be detected with 80% power. That's more than twice the average effect. A finding of no detectable heterogeneity is plausible and acceptable per the prompt.

**What is endogenous stratification and how will you avoid it?**
If we fit a prognosis model on control patients and use it to score those same patients, each control patient's predicted risk partly reflects their own realized outcome. Controls with bad outcomes get pushed into the high-risk group, which makes the control arm look worse in high-risk groups and better in low-risk groups, biasing the estimated effects by group (Abadie, Chingos and West 2018). The fix is to never score a patient with a model trained on their own outcome: leave-one-out or K-fold cross-fitting for control patients, and the full-control model for treated patients, whose outcomes were never used.

**Why fit the prognosis model on control patients only?**
The index should measure risk without aspirin. Fitting on controls predicts each patient's untreated outcome, Y(0). Fitting on everyone would mix in the treatment effect.

**Why use DML in a randomized trial where the propensity score is known?**
The propensity score is known (about 0.5), so DML's main gain is in the outcome models. Flexible learners can capture nonlinearities and interactions that our linear IRA misses, which can reduce the standard error further. Cross-fitting prevents overfitting bias. It also answers the prompt's question about robustness to the choice of ML method.

**Why IPW with an estimated propensity score if you know the true one?**
As a robustness check. Estimating the propensity score in an RCT can slightly improve precision by correcting chance imbalances, similar to regression adjustment.

---

## Part 4: Numbers cheat sheet

| Quantity | Value |
|---|---|
| Raw rows | 18,304 |
| After dropping duplicates | 18,301 (9,148 aspirin, 9,153 control) |
| Share assigned aspirin | 0.4999 |
| Dead or dependent, control / aspirin | 63.8% / 62.2% |
| Dead, control / aspirin | 22.6% / 21.4% |
| Outcome mix, control (dead / dependent / not recovered / recovered) | 22.6% / 41.2% / 19.6% / 16.6% |
| Outcome mix, aspirin | 21.4% / 40.8% / 20.1% / 17.7% |
| DIM, death or dependence | −1.62 pp (SE 0.71), CI [−3.01, −0.22] |
| IRA Set 1 / 2 / 3 | −1.71 (0.64) / −1.72 (0.64) / −1.53 (0.62) |
| Interaction tests (IRA Set 1 / 2 / 3) | p = 0.26 / 0.61 / 0.07 |
| DIM, death only | −1.20 pp (SE 0.61), CI [−2.40, −0.00] |
| IRA, death only, Sets 1 / 2 / 3 | −1.28 / −1.27 / −1.16 (all SE 0.55) |
| SE reduction from adjustment | 10 to 13% |
| Number needed to treat | about 60 (1 / 0.0162 ≈ 62) |
| Relative reduction | about 2.5% (1.62 / 63.8) |
| Max SMD (42 columns) | 0.021 (atrial fibrillation) |
| "Can't assess" share, RDEF5 / RDEF6 / RDEF7 | 21% / 18% / 8% |
| Duplicate impact on DIM | −1.617 → −1.616 |
| Regressors in Set 1 / 2 / 3 | 10 / 15 / 38 (12 / 18 / 42 columns before dropping baselines) |
| Baseline levels | alert (F), PACS, CT without infarct, Europe |
| Smallest region | Africa, 62 patients |

---

## Part 5: Weak spots to be upfront about

- **Death-only DIM is borderline.** Its CI upper bound is −0.00. The adjusted death-only estimates are clearly significant (SE 0.55), but don't oversell the unadjusted one.
- **Sample extract.** We have 18,301 of nearly 20,000 enrolled patients and don't know exactly why the rest are missing.
- **No compliance data,** so we can only estimate ITT.
- **Limited power for heterogeneity.** Differences smaller than about 3.6 points between halves of the sample are hard to detect.
- **Trial design details** (heparin factorial, blinding) are from our understanding of the IST and should be checked against the original paper before stating them firmly.
- **Progress report wording to fix.** "IRA will do strictly the same as or better" should be "asymptotically no less precise." The report also says "18,301 patients with no missing values" in a way that could suggest rows were dropped for missingness; the raw data had no missing values, and only the 3 duplicates were dropped.

## References

- Abadie, A., Athey, S., Imbens, G. and Wooldridge, J. (2023). When should you adjust standard errors for clustering? *Quarterly Journal of Economics*.
- Abadie, A., Chingos, M. and West, M. (2018). Endogenous stratification in randomized experiments. *Review of Economics and Statistics*.
- Chernozhukov, V. et al. (2018). Double/debiased machine learning for treatment and structural parameters. *Econometrics Journal*.
- Freedman, D. (2008). On regression adjustments to experimental data. *Advances in Applied Mathematics*.
- International Stroke Trial Collaborative Group (1997). The International Stroke Trial (IST). *The Lancet*.
- Lin, W. (2013). Agnostic notes on regression adjustments to experimental data: reexamining Freedman's critique. *Annals of Applied Statistics*.
