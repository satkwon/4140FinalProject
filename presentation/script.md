# Presentation script and Q&A prep

For the deck `presentation/Does Aspirin Help After a Stroke, and for Whom.pptx` (13 slides). Every number here comes from the code in `code/01` to `code/06` and matches the slides.

- **Part 1:** talk track, slide by slide, with what to point at and what to do if asked
- **Part 2:** the 60-second version, for when time runs short or someone asks "so what did you find?"
- **Part 3:** decision log: every choice, why we made it, and whether it matters
- **Part 4:** anticipated questions with answers, by topic
- **Part 5:** numbers cheat sheet
- **Part 6:** weak spots and how to handle them
- **Part 7:** checklist for presentation day
- Variable glossary and references at the end

---

## Part 1: Talk track

**Split:** Presenter 1 takes slides 1 to 8 (setup and Q1). Presenter 2 takes slides 9 to 13 (Q2, Q3 and the summary). The handover is at the end of slide 8.

**Timing:** about 19 minutes.

| Slide | Title | Presenter | Time |
|---|---|---|---|
| 1 | Does aspirin help after a stroke, and for whom? | 1 | 0:30 |
| 2 | Research questions and data | 1 | 1:15 |
| 3 | Variables and data cleaning | 1 | 1:30 |
| 4 | Identification strategy | 1 | 1:45 |
| 5 | Estimators for the average treatment effect | 1 | 1:45 |
| 6 | Estimates of the average effect | 1 | 1:30 |
| 7 | Checking homogeneity with CRA and IRA | 1 | 1:15 |
| 8 | Robustness checks | 1 | 1:45 |
| 9 | Subgroup effects | 2 | 2:00 |
| 10 | How we build the prognosis index | 2 | 1:30 |
| 11 | Naive vs. cross-fit prognosis index | 2 | 1:30 |
| 12 | Effect of aspirin by prognosis group | 2 | 1:45 |
| 13 | Summary of findings | 2 | 1:00 |

**If you're short on time:** cut slide 10 to one sentence ("we score every patient with a model that was not fit on their own outcome; the next slide shows why") and on slide 5 talk only about IRA and DML. That saves about 2 minutes.

The talk track below matches the speaker notes in the deck. Say it in your own words; it's there so you know what each slide needs to cover.

---

### Slide 1: Does aspirin help after a stroke, and for whom? (0:30, Presenter 1)

> Hi, we are Nathan Kwon and Jisung Choo. We used the International Stroke Trial to look at three questions: whether aspirin given right after a stroke lowers the chance of being dead or dependent on others six months later, which patients benefit more or less, and whether a prognosis score can identify the patients who benefit less. We will go through the data and identification first, then the results for each question.

---

### Slide 2: Research questions and data (1:15, Presenter 1)

**Point at:** the three question cards on the left, then the three numbers on the right.

> Aspirin is a standard treatment after stroke, but it also raises the risk of bleeding, so the net benefit could differ across patients. Earlier work suggested that patients with a poor prognosis benefit less, but the subgroup results were not conclusive. Our three questions are the overall effect, which subgroups benefit more or less, and whether a prognosis index can find the patients who benefit less.
>
> The data have 18,301 patients after cleaning: 9,148 assigned aspirin and 9,153 not. The outcome is common: 63 percent of patients were dead or dependent at six months. There are 20 baseline covariates, all measured before randomization, which become 42 columns once the categorical variables are turned into dummies.

---

### Slide 3: Variables and data cleaning (1:30, Presenter 1)

**Point at:** the right column (definitions), then the three cards on the left (cleaning decisions).

> The treatment is RXASP, assignment to aspirin, so we estimate the effect of being assigned aspirin. The outcome is OCCODE 1 or 2, dead or dependent at six months, and we use death alone as a sensitivity check.
>
> We made three cleaning decisions. First, three rows were identical on all 22 variables and all were in the control arm, so we dropped them as duplicates. This changes the estimate by 0.001 points. Second, one patient had an infarct visible on CT but was coded as not having a CT, so we recoded CT to done. Third, the neurological deficit variables have a "can't assess" category that is fairly common, 21 percent for RDEF5. These patients usually can't be assessed because they are very ill, so we kept it as its own category instead of treating it as missing. Categorical variables become dummies with one baseline level dropped, which leaves 38 regressors. There are no missing values.

**Key numbers:** 18,304 → 18,301 rows. Duplicate impact: −1.617 → −1.616 pp. "Can't assess": 21% (RDEF5), 18% (RDEF6), 8% (RDEF7).

---

### Slide 4: Identification strategy (1:45, Presenter 1)

**Point at:** the dot plot, then the three items on the right.

> Our identification comes from the randomization. Because aspirin was randomly assigned, it is independent of the potential outcomes, so the control group is a valid comparison for the aspirin group.
>
> One detail: the IST assigned patients by computer using minimization, which balances the arms on prognostic factors, and our data don't record that algorithm. So we don't assume the propensity score is exactly 0.5. We assume assignment is random given the baseline covariates, we adjust for the covariates, and we estimate the propensity score.
>
> The balance check supports this. Each dot is one of the 42 covariate columns. The largest standardized difference is 0.021, well below the usual 0.1 cutoff, and a joint test of whether the covariates predict treatment gives p = 0.999.
>
> Our estimand is the intention-to-treat effect, the effect of being assigned aspirin. We don't observe whether patients actually took it.

**Key numbers:** max |SMD| 0.021 (atrial fibrillation). Joint balance test: likelihood-ratio χ² = 16.3 on 38 df, p = 0.999.

---

### Slide 5: Estimators for the average treatment effect (1:45, Presenter 1)

**Point at:** the five cards left to right. The two dark cards are the main estimators.

> We estimate the average treatment effect five ways. The difference in means is the benchmark. It is unbiased because of randomization, but it is noisy.
>
> Our main linear estimator is interactive regression adjustment from Lab 2. It regresses the outcome on treatment, the demeaned covariates and their interactions with treatment, and it is asymptotically at least as precise as the difference in means.
>
> IPW weights by an estimated propensity score.
>
> Our main machine learning estimator is DML with the doubly robust AIPW score from Lab 7, estimated with the DoubleML package. We fit the outcome and propensity models with logit, lasso, random forest and boosting, using 5-fold cross-fitting so overfitting doesn't bias the estimate.
>
> Classic regression adjustment leaves out the interactions, which assumes the effect is the same for everyone, so comparing CRA and IRA is our check on homogeneous versus heterogeneous effects. We use three control sets that we fixed before looking at results.

**Key numbers:** 5 folds; median over 5 random splits; DoubleML interactive regression model (IRM) with the ATE score.

---

### Slide 6: Estimates of the average effect (1:30, Presenter 1)

**Point at:** the chart top to bottom, then the two blue rows, then the callouts on the right.

> This chart shows every estimate. Each row is an estimator, the dot is the estimate in percentage points, and the line is the 95 percent confidence interval. All of them are between about minus 1.5 and minus 1.7, and every interval excludes zero. Across all control sets and learners the range is 1.5 to 1.9 points.
>
> Our main linear estimate, IRA with all covariates, is minus 1.53 with a standard error of 0.62. Our main machine learning estimate, DML with lasso, is minus 1.56 with a standard error of 0.62. That means treating roughly 60 patients prevents one death or dependency, a relative reduction of about 2 to 3 percent.
>
> For death alone the estimates are smaller, about minus 1.0 to minus 1.4, and with all covariates the DML intervals include zero, so the main outcome is the more robust result.

**If asked why lasso is the main ML estimate:** it has the best out-of-fold prediction of the outcome (Brier score 0.1740, tied with logit), and its estimated propensity scores are stable, all close to 0.5. Random forest gives −1.72 and boosting −1.60, so the choice doesn't change the answer.

---

### Slide 7: Checking homogeneity with CRA and IRA (1:15, Presenter 1)

**Point at:** the two model cards (CRA, then IRA), the third card, then the three results on the right.

> The prompt asks whether our estimate depends on assuming the same effect for everyone. For linear models, CRA and IRA give us a direct way to check this, following Note 2.
>
> CRA regresses the outcome on treatment and the covariates with one slope for each covariate in both arms, so it assumes the treatment effect tau is the same for every patient. IRA adds interactions between treatment and the demeaned covariates. Then a patient's effect is tau plus gamma times their covariates, so the effect can vary, and because the covariates are demeaned, tau is still the average effect.
>
> If the effect really is the same for everyone, gamma is zero and the two models estimate the same thing. So we do two things. First, we compare the estimates: CRA and IRA are the same to two decimals on all three sets, minus 1.71, minus 1.72 and minus 1.53. Second, we test whether all the interactions are zero. With all 38 interactions the p-value is 0.07, and it is 0.26 and 0.61 with the smaller sets, so there is little evidence that the effect varies linearly with the covariates.
>
> This check only covers linear differences, so we use DML, the subgroup analysis and the prognosis index to look for other kinds of heterogeneity.

**If asked why the estimates would differ under heterogeneity:** under unconfoundedness, Note 2 shows the CRA coefficient equals the ATE only if the homogeneous model is true; IRA recovers it under the heterogeneous model. In our trial the propensity score is close to 0.5 for everyone and the arms are almost exactly equal in size, so CRA would stay close to the ATE even with some heterogeneity. That's why the interaction test, not the comparison of estimates, is the direct test of homogeneity.

**Key numbers:** CRA = IRA: −1.71 / −1.72 / −1.53 (SE 0.64 / 0.64 / 0.62). Joint interaction test p = 0.26 / 0.61 / 0.07 for sets 1 / 2 / 3.

---

### Slide 8: Robustness checks (1:45, Presenter 1)

**Point at:** cards A, B and C, then the overlap chart.

> The prompt asks about robustness in three ways. For control sets, going from no controls to all 38 columns, the estimate stays between minus 1.53 and minus 1.72, and the standard error falls from 0.71 to 0.62. For machine learning methods, the four learners across all three control sets give minus 1.56 to minus 1.89. For homogeneous versus heterogeneous effects, CRA and IRA are the same to two decimals, and the joint test that all 38 interactions are zero gives p = 0.07, so there is little evidence that the effect varies linearly with the covariates.
>
> The bottom left shows the estimated propensity scores, aspirin patients above the axis and controls below. The logit scores range from 0.33 to 0.65 and look the same in both arms, so there are no extreme weights. IPW gives minus 1.53.
>
> [Presenter 2] will now cover the heterogeneity questions.

---

### Slide 9: Subgroup effects (2:00, Presenter 2)

**Point at:** the forest plot (left panel, then right), the consciousness rows in blue, then the three numbers at the bottom.

> For Q2 we chose six subgroup variables before looking at the results: age, sex, atrial fibrillation, stroke subtype, consciousness and region. To get each subgroup's effect we use the AIPW scores from the DML step. Each patient's score is a noisy estimate of that patient's treatment effect, so the average score within a subgroup estimates the subgroup's effect. The dashed line is the overall effect, minus 1.57.
>
> Instead of looking at which subgroups are individually significant, we test for each variable whether all its subgroup effects are equal, and we use a Holm correction because we test six variables.
>
> The only variable close to significant is consciousness. Fully alert patients gain about 2.1 points and drowsy or unconscious patients gain about nothing, with p = 0.045 (0.026 to 0.045 across the four learners). After the Holm correction p = 0.27, so we don't treat it as a finding. Drowsy and unconscious patients also have the worst prognosis, 89 percent dead or dependent without aspirin, which leads into Q3.

**Key numbers:** alert −2.12 (CI −3.60 to −0.64); drowsy or unconscious +0.24 (−1.53 to +2.01). Equality p, unadjusted: age 0.23, sex 0.20, AF 0.97, subtype 0.90, consciousness 0.045, region 0.33.

---

### Slide 10: How we build the prognosis index (1:30, Presenter 2)

**Point at:** steps 1 to 4, then the dark box at the bottom.

> For Q3 we build a prognosis index, which is each patient's predicted risk of being dead or dependent without aspirin. First, we fit a logit of the outcome on all covariates using only control patients.
>
> Second, we score patients out of fold. If we fit the model on the controls and then scored the same controls, each control's score would partly reflect its own outcome. Controls with bad outcomes would be put in the high-risk groups and controls with good outcomes in the low-risk groups, but treated patients would not be affected. This is called endogenous stratification, and it creates differences in the treatment effect that aren't real. So we split the data into five folds and score each fold with a model fit on the controls in the other folds, and we repeat this over 20 random splits.
>
> Third, we sort patients into fifths by predicted risk. Fourth, we compare aspirin and control patients within each fifth and test for a trend.

---

### Slide 11: Naive vs. cross-fit prognosis index (1:30, Presenter 2)

**Point at:** the grey points, the blue points, then "Prediction accuracy."

> This slide shows why the out-of-fold scoring matters. We built the same index with a random forest, which overfits easily. The grey points score the controls with the model that was fit on them. That version says the best-prognosis patients are harmed by aspirin by about 17 points and the higher-risk patients benefit by up to 12 points.
>
> The blue points use cross-fitting, and the result is the opposite: the best-prognosis fifth benefits by about 5 points and the worst fifth doesn't benefit.
>
> The prediction accuracy shows the problem. The naive model predicts the controls much better than the treated patients, with an AUC of 0.93 versus 0.80, because it has fit the controls' outcomes. With cross-fitting the AUCs are 0.79 and 0.80. So the naive result comes from the procedure, not the data.

**If asked why the logit doesn't show this as strongly:** a logit has only 39 parameters fit on 9,153 controls, so it barely overfits (naive AUC 0.80 vs 0.80). The bias is there but small: the naive logit trend is 0.46 pp per 10 pp instead of 0.60. Flexible learners make the problem much worse.

---

### Slide 12: Effect of aspirin by prognosis group (1:45, Presenter 2)

**Point at:** the five fifths left to right, then the three callouts.

> With cross-fitting, the logit index gives a clear pattern. In the best-prognosis fifth, where the untreated risk is about 30 percent, aspirin lowers the risk by 5.5 percentage points. In the worst fifth, where the untreated risk is 93 percent, the effect is plus 0.6 with a confidence interval around zero.
>
> The trend test shows that the benefit shrinks by about 0.6 points for every 10 points of untreated risk, with p = 0.009, and the difference between the best and worst fifths is 5.9 points with p below 0.001. The random forest index gives the same pattern, p = 0.007.
>
> This is not only a ceiling effect, because it also shows up in relative terms. The best fifth has a risk ratio of 0.82, and the worst fifth has a risk ratio of 1.01 with a confidence interval of 0.99 to 1.02, which does not include the overall risk ratio of 0.97. So patients with a worse prognosis benefit less.

**Key numbers by fifth (cross-fit logit):** untreated risk 30 / 47 / 66 / 83 / 93%; effect −5.47 / −0.56 / −0.65 / −2.01 / +0.56 pp; risk ratio 0.82 / 0.99 / 0.99 / 0.98 / 1.01.

---

### Slide 13: Summary of findings (1:00, Presenter 2)

**Point at:** the three cards, then the caveats line.

> To summarize. For Q1, aspirin lowers the chance of being dead or dependent at six months by about 1.5 to 1.9 percentage points, and this holds across control sets, machine learning methods, and whether we assume the same effect for everyone. For Q2, no subgroup difference survives the multiple-testing correction. The difference between alert and drowsy patients is only suggestive. For Q3, the cross-fit prognosis index shows that the benefit is concentrated in patients with a good prognosis, about 5.5 points in the best fifth and nothing in the worst.
>
> Two caveats: these are effects of being assigned aspirin, and the index shows who benefits but not why. Thank you, we are happy to take questions.

---

## Part 2: The 60-second version

> Aspirin given right after an ischaemic stroke lowers the chance of being dead or dependent at six months by about 1.5 to 1.9 percentage points, roughly one patient in sixty. That's identified by the trial's randomization, and it holds with no controls or 38, with linear regression or four machine-learning methods, and whether or not we let effects vary. No pre-specified subgroup differs reliably once we correct for testing six variables, though fully alert patients seem to benefit more than drowsy ones. A prognosis index, built so that no patient is scored by a model that saw their own outcome, shows the benefit is concentrated in patients with a good prognosis: a 5.5 point reduction in the best fifth and nothing in the worst, on both the absolute and relative scales.

**One sentence per question:**
- **Q1:** −1.5 to −1.9 pp, robust to controls, ML methods and effect model.
- **Q2:** nothing survives multiple-testing correction; consciousness is suggestive (p = 0.045, Holm 0.27).
- **Q3:** benefit falls with untreated risk (trend p = 0.009): −5.5 pp in the best fifth, +0.6 in the worst.

---

## Part 3: Decision log

| Decision | What we did | Why | Alternative | Does it matter? |
|---|---|---|---|---|
| Treatment | `D = 1` if `RXASP == "Y"` | Randomized assignment; identifies an ITT effect | Actual aspirin use (not in the data) | Defines the estimand |
| Primary outcome | `OCCODE ∈ {1, 2}`: dead or dependent at 6 months | Prompt's suggested outcome; standard stroke composite | Ordinal 4-level outcome | Defines the estimand |
| Sensitivity outcome | `OCCODE == 1`: dead | Objective; can't be misclassified | — | Same direction, weaker: −1.0 to −1.4 pp |
| Duplicates | Dropped 3 exact duplicate rows | Identical on all 22 variables incl. continuous ones; all controls | Keep them | No: −1.617 → −1.616 |
| Impossible CT record | 1 row with `RVISINF = Y`, `RCT = N` → `RCT = Y` | A visible infarct on CT implies a CT was done | Drop the row | No: 1 of 18,301 |
| "Can't assess" in `RDEF1–8` | Separate indicators for Y and C, N as baseline | C is common (up to 21%) and signals severity | Treat as missing; drop or impute | Keeps every patient; adds precision |
| CT variables | Combined into 3-level `CT_status` | `RVISINF` only means something if CT was done | Two separate dummies | Same information, cleaner |
| Categorical coding | Dummies; most common level as baseline | Avoids collinearity with the intercept | Another baseline | No effect on the treatment coefficient |
| Control sets | Nested, pre-specified: Set 1 (10 regressors), Set 2 (15), Set 3 (38) | Robustness without a specification search | One set | Estimates −1.53 to −1.72 |
| Identifying assumption | (Y(1), Y(0)) ⟂ D given X | Randomization used minimization; mechanism not in our data | Unconditional independence with known p = 0.5 | Justifies adjusting and estimating the propensity score |
| Propensity score | Estimated (logit; four learners in DML) | Assignment mechanism not documented | Plug in 0.5 | Estimates all near 0.5; IPW −1.53 |
| Main linear estimator | IRA (Lab 2) | Asymptotically never less precise than DIM; valid with heterogeneous effects | CRA; DIM | CRA = IRA here |
| Homogeneity check | CRA vs IRA | Course's homogeneous vs heterogeneous model (Note 2) | PLR vs AIPW | Identical to two decimals |
| Main ML estimator | DML with the AIPW score, using the DoubleML package (interactive regression model) | Doubly robust; standard implementation of cross-fitting and the median rule | Writing the estimator ourselves | — |
| Learners | Logit, lasso, random forest, boosting; fixed settings | Range from linear to very flexible; prompt asks about robustness to ML method | Tuned learners | −1.56 to −1.89 |
| Cross-fitting | 5 folds, median over 5 random splits | Prevents overfitting bias; splits reduce randomness | 1 split; more folds | Split-to-split spread ~0.05 pp |
| Outcome model | Linear probability / risk difference | Clinically interpretable; consistent under randomization | Logit odds ratios | Keeps one clear estimand |
| Standard errors | HC2 robust | Equals the Neyman variance for DIM | HC1, HC3 | Tiny differences at n = 18,301 |
| Clustering | None | Patient-level randomization; no hospital ID in data | Cluster by hospital | Not needed for this design |
| Subgroups | 6 variables fixed in advance; mean AIPW score per subgroup | Pre-specification avoids searching; AIPW scores are already adjusted | IRA within each subgroup | Same conclusion |
| Subgroup inference | Equality test per variable + Holm for 6 tests | Tests differences, not individual significance | Report each subgroup's p | Consciousness: 0.045 → 0.27 |
| Main subgroup learner | Lasso, Set 3 | Ties for best outcome fit; stable propensity scores; Set 3 contains every subgroup variable | Other learners | Consciousness p 0.026 to 0.045 with all four |
| Prognosis model | Logit on controls only, all 38 regressors | Predicts untreated risk Y(0); transparent | Fit on everyone (mixes in the effect) | Random forest index agrees |
| Prognosis scoring | Out-of-fold (5 folds), 20 random splits, median | Avoids endogenous stratification | Naive in-sample scoring | Naive random forest reverses the answer |
| Prognosis groups | Fifths of predicted risk | Fixed in advance; ~3,660 patients each | Tertiles, deciles, continuous | Trend test uses the continuous score |
| Estimand | ITT | Adherence not observed | Effect of taking aspirin (needs compliance data) | Conservative for the effect of taking it |

---

## Part 4: Anticipated questions

### Data and cleaning

**How do you know the 3 duplicates aren't different patients who happen to match?**
They match on all 22 variables, including three continuous ones (age, blood pressure, hours since onset), which is very unlikely by chance. And it doesn't matter: all three are controls, and the estimate is −1.617 with them and −1.616 without.

**Why recode the CT record instead of dropping it?**
"Infarct visible on CT" can only be true if a CT was done, so "no CT" is the likely error. It's one patient of 18,301; any reasonable choice gives the same answer.

**Why keep "can't assess" as a category instead of treating it as missing?**
It's common (21% for RDEF5) and not random: deficits usually can't be assessed because the patient is too impaired, so it predicts outcomes. For a baseline covariate in a randomized trial, coding it as its own indicator can't bias the treatment effect, and it keeps every patient.

**Why death or dependence?**
It's the prompt's suggested outcome and the standard composite in stroke trials: it captures both mortality and loss of independence. We check death alone because it's objective.

**Why isn't "not recovered" (OCCODE 3) a bad outcome?**
Those patients are alive and independent, though not fully recovered. We follow the standard definition. An ordinal analysis over all four categories would be a reasonable extension.

**The trial enrolled 19,435 patients; you have 18,301. Is that a selection problem?**
We were given an extract, so some patients aren't in our data, possibly those without six-month follow-up. If that depended on treatment it could bias the estimate. What we can check is balance in the sample we have, and it's excellent (max SMD 0.021, joint test p = 0.999), which is consistent with the missing patients being unrelated to treatment. It doesn't prove it, so we list it as a limitation.

**Why 42 columns on slides 2 and 4 but 38 regressors on slide 3?**
42 is every category as its own column; 38 is the regressors after dropping one baseline level for each categorical variable (consciousness, stroke subtype, CT status, region), which the regressions need to avoid collinearity.

### Identification

**What exactly is your identifying assumption?**
Assignment is as good as random given the baseline covariates: (Y(1), Y(0)) ⟂ D | X. Plus SUTVA: one patient's assignment doesn't affect another's outcome, which is reasonable for an individual drug.

**Isn't the propensity score known in a randomized trial?**
Not here. The IST allocated patients by computer using minimization, which tilts each assignment toward balancing the arms on prognostic factors, so the chance of assignment can depend on a patient's characteristics and on earlier patients. Our data don't record the algorithm. So we estimate the propensity score. The estimates are all close to 0.5 (49.99% were assigned aspirin) and the covariates are balanced: evidence of near-random assignment, not knowledge of the design.

**If assignment depended on covariates through minimization, is your estimate still valid?**
Yes, as long as the minimization factors are among our covariates: then assignment is random given X, which is unconfoundedness given X (Note 2). Our covariates include the usual prognostic factors, and the difference in means, which uses no covariates, agrees with every adjusted estimate, so any dependence is weak. Check the Lancet methods for the exact minimization factors.

**Why ITT and not the effect of actually taking aspirin?**
We don't observe adherence after assignment; `RASP3` is aspirin before randomization. Estimating the effect of taking aspirin would need compliance data, for example to use assignment as an instrument. ITT is also the effect of the decision a clinician makes: offering aspirin.

**If treatment is randomized, why check balance at all?**
Randomization balances covariates in expectation, not in every sample. The check confirms the randomization worked and that our extract wasn't selected in a way that broke it.

**Why standardized differences rather than t-tests?**
With 18,000 patients, t-tests flag differences too small to matter. SMDs measure size. We also report a joint test (p = 0.999).

**The IST also randomized heparin. Does that affect your aspirin estimate?**
The IST was a factorial trial: half the patients were allocated heparin, independently of aspirin. Heparin isn't in our extract, but because it was randomized independently it's balanced across our aspirin arms. Our estimate is the effect of aspirin averaged over the trial's heparin mix. The trial reported no interaction between aspirin and heparin.

**Was the trial blinded? Could that bias the outcome?**
No, the IST was open: no placebo. If assessors knew the treatment, a judgment-based outcome like dependence could be affected. Death is objective and points the same way (about −1.2 pp with regression adjustment), which is reassuring, though it's weaker.

### Regression adjustment

**Why adjust at all if the difference in means is unbiased?**
Precision, and protection against chance imbalance. Covariates that predict the outcome absorb residual variance: the standard error falls from 0.71 to 0.62–0.64, 10 to 13 percent. And because assignment used minimization, adjusting for the covariates is what makes the identifying assumption hold.

**What's the difference between CRA and IRA?**
CRA: Y = α + τD + X′β + ε. One slope per covariate for both arms, which implicitly assumes a common effect. IRA: Y = α + τD + X̃′β + D·X̃′γ, where X̃ is X minus its mean: separate slopes per arm, equivalent to a regression in each arm averaged over the whole sample.

**Why demean the covariates in IRA?**
With interactions, the coefficient on D is the effect at X̃ = 0. Demeaning puts that at the sample average, so τ is the average treatment effect.

**Why is IRA better than CRA?**
Freedman (2008) showed CRA can be less precise than the difference in means when effects vary; IRA with robust standard errors is asymptotically never less precise. Lab 2's simulation shows both.

**Then why are CRA and IRA identical?**
The arms are almost exactly equal in size (9,148 vs 9,153), and with equal arms CRA's problem largely disappears; and the interactions are small (joint p = 0.07).

**The interaction test gives p = 0.07. Isn't that evidence of heterogeneity?**
Suggestive at most. It jointly tests 38 interactions, Sets 1 and 2 show nothing (p = 0.26, 0.61), and it only captures linear heterogeneity. That's exactly why we do the subgroup and prognosis analyses carefully instead of reading it off this test.

**Why a linear probability model for a binary outcome?**
We want the risk difference, which is the clinically meaningful effect. Under randomization the adjusted estimators are consistent for the average effect even if the linear model is wrong; regression is a precision tool here, not a model that has to be true. Predicted probabilities outside 0–1 don't matter because we only interpret the treatment coefficient.

**Why not logit?**
A logit gives an odds ratio, which is non-collapsible: the adjusted odds ratio is a different estimand from the unadjusted one even with perfect balance. Average marginal effects would be an alternative.

**Why HC2? Why not cluster by hospital?**
HC2 reproduces the Neyman variance estimator for the difference in means. Clustering is for cluster-level assignment; patients were randomized individually, and our data have no hospital ID.

**Why does the estimate move from −1.72 (Set 2) to −1.53 (Set 3)?**
0.2 points against a standard error of 0.6, well within noise. Different covariates correct slightly different chance imbalances.

**Aren't 38 controls plus 38 interactions too many?**
77 parameters for 18,301 patients, about 238 per parameter. The standard error falls rather than rises, which is the practical check.

### Machine learning and DML

**Why use DML in a randomized trial?**
With 20 covariates the possible interactions and nonlinearities are too many to specify by hand. DML lets flexible learners estimate them, and the doubly robust score keeps the effect estimate insensitive to small errors in those learners. It also answers the prompt's question about robustness to ML methods. In our data it gave no extra precision over IRA (SE 0.62 vs 0.62): the relationships are close to linear on the logit scale.

**What is the AIPW score?**
ψᵢ = ĝ₁(Xᵢ) − ĝ₀(Xᵢ) + Dᵢ(Yᵢ − ĝ₁(Xᵢ))/m̂(Xᵢ) − (1 − Dᵢ)(Yᵢ − ĝ₀(Xᵢ))/(1 − m̂(Xᵢ)): the outcome models' predicted effect, corrected by the weighted prediction errors (Note 6, Lab 7). The ATE is the mean of ψ, with SE = sd(ψ)/√n. It's consistent if either the outcome models or the propensity model is right.

**What is cross-fitting and why do you need it?**
Split patients into 5 folds; fit every model on 4 folds, predict the 5th, and rotate. Each patient's predictions come from models that never saw their outcome. Without it, a random forest can partly memorize outcomes, and that overfitting leaks into the effect estimate. Slide 11 shows the same problem in Q3.

**Why 5 folds, and why repeat the split?**
5 folds is standard: each model trains on 80% of 18,301 patients. The estimate depends slightly on which patients land in which fold, so we repeat with 5 random splits and take the median; the SE adds the spread across splits (Chernozhukov et al. 2018). Lasso also chooses its penalty by its own 5-fold cross-validation inside each training set; that's separate.

**Which DoubleML model did you use?**
The interactive regression model (`DoubleMLIRM`) with the ATE score, which is the AIPW score above. It handles the cross-fitting (5 folds), repeats it over 5 random splits and combines them with the median rule. We pass it the four learners through `mlr3`, and use its per-patient scores for the subgroups and its propensity predictions for the overlap check.

**Which learner predicts best?**
On all covariates, out-of-sample R² for the outcome is 0.253 for logit and lasso, 0.251 for boosting and 0.242 for random forest. Logit is as good as the flexible methods, so the relationships are close to linear on the logit scale, which is why ML doesn't beat regression adjustment.

**Why weren't the learners tuned?**
Fixed settings chosen in advance keep the comparison transparent and avoid tuning toward a result: lasso's penalty by cross-validation, random forest with 500 trees and minimum node size 20, boosting with 300 rounds of depth-3 trees at learning rate 0.05. The results barely differ across learners, so tuning wouldn't change the answer.

**Where's the homogeneous vs heterogeneous comparison in the ML results?**
It's CRA vs IRA: the course's homogeneous and heterogeneous treatment effect models (Note 2). AIPW, like IRA, allows heterogeneous effects. In a randomized trial both target the average effect, which is why they agree.

### Propensity score, IPW and overlap

**Your random forest and boosting propensity scores range from about 0.28 to 0.76. Isn't that a problem?**
They're fitting noise: the scores can't tell aspirin patients from controls (AUC 0.48 to 0.49 with every learner), and the arms' average scores differ by at most 0.002. Lasso finds nothing that predicts assignment and puts everyone at 0.50. The AIPW estimates barely change across learners because the doubly robust score is insensitive to propensity errors when the outcome model is good. No score is near 0 or 1; the largest inverse-propensity weight is 3.9, so the 0.01 trimming never binds.

**What does IPW give, and why is its SE larger?**
Hajek (normalized) IPW with a logit propensity score gives −1.71, −1.72 and −1.53 on Sets 1 to 3, SE 0.71. The SE treats the propensity score as known, which is conservative; with an estimated score the true SE is somewhat smaller (Hirano, Imbens and Ridder 2003).

**Why the Hajek rather than the Horvitz–Thompson IPW?**
Hajek normalizes the weights, so adding a constant to every outcome doesn't change the estimate, and it's more stable in finite samples (Note 4).

### Subgroups

**How do you get a subgroup effect from AIPW?**
Each patient's cross-fitted score ψᵢ has expected value equal to their conditional effect τ(Xᵢ). So its average over a subgroup estimates that subgroup's average effect, with SE = sd(ψ)/√n. We average each patient's score over the 5 splits first. All six subgroup variables are in the outcome models.

**How did you avoid finding false subgroup effects?**
The six variables were fixed in the cleaning script before any results. We report all of them, test whether effects differ across each variable's levels rather than whether each subgroup is individually significant, and Holm-adjust for six tests.

**What exactly is the equality test?**
Regress ψ on the variable's subgroup dummies with robust (HC2) standard errors and jointly test that all the dummy coefficients are zero: every subgroup has the same effect.

**Why Holm rather than Bonferroni?**
Holm controls the same family-wise error rate and is never less powerful than Bonferroni.

**So does aspirin not work in drowsy or unconscious patients?**
We can't say that. Their estimate is +0.24 with an interval from −1.53 to +2.01, which includes the overall effect of −1.57. The difference from alert patients has p = 0.045 unadjusted but 0.27 after correction. It's a hypothesis, and the prognosis index is our way of testing it more powerfully.

**What about age, where 65 to 74 benefit most and 85+ least?**
The pattern isn't monotone (under 65: −1.50; 65–74: −3.06; 75–84: −1.01; 85+: +0.61), and the equality test gives p = 0.23 before any correction.

**Oceania looks harmed.**
+2.24 from 1,016 patients, with an interval from −3.1 to +7.5. Small subgroups produce extreme estimates by chance, which is why we test equality instead of reading individual estimates.

**Do you have the power to detect subgroup differences?**
Limited. Subgroup SEs range from 0.7 to 2.7 points; for two halves of the sample, the SE of the difference is about 1.3, so a difference would need to be about 3.6 points to be detected with 80% power, more than twice the average effect. That's another reason for the prognosis index, which pools all covariates into one dimension.

**Why might the subgroups be fair or unfair to use clinically?**
Consciousness, stroke subtype and atrial fibrillation are clinical signs a doctor sees at admission. Sex and region aren't sensible bases for treatment decisions even if they showed differences, which they don't.

### Prognosis index (Q3)

**Why fit the prognosis model on controls only?**
The index should measure risk without aspirin, Y(0). Fitting on everyone would mix the treatment effect into the score.

**What exactly is endogenous stratification?**
If a model is fit on the controls and then used to score those same controls, each control's predicted risk partly reflects its own realized outcome. Controls who did badly get pushed into high-risk groups and lucky ones into low-risk groups, while treated patients aren't affected. That makes the control arm look worse in high-risk groups and better in low-risk groups, biasing the effect by group (Abadie, Chingos and West 2018).

**How does your procedure avoid it?**
Every patient, control or treated, is scored by a model fit on the controls in the other four folds, so no one's score uses their own outcome, and both arms are scored the same way. We repeat over 20 random splits and take the median.

**Why do the naive and cross-fit logit results look similar, but the random forest ones are so different?**
A logit has 39 parameters fit on 9,153 controls, so it barely memorizes (naive AUC 0.80 for controls vs 0.80 for treated). The bias is there but small: the naive logit trend is 0.46 pp per 10 pp instead of 0.60. A random forest memorizes heavily (AUC 0.93 vs 0.80), and the bias reverses the answer.

**Why the logit for the main index and not the random forest?**
It's as accurate (cross-fit AUC 0.79 for both), transparent, and was fixed in advance. The random forest index gives the same pattern (trend p = 0.007).

**Why fifths?**
Fixed in advance as a balance between resolution and precision: about 3,660 patients each. The trend test uses the continuous score, so it doesn't depend on the cut points.

**How is the trend test defined?**
A robust regression of Y on D, the predicted risk, and D × risk. The interaction coefficient is how the effect changes with untreated risk: +0.60 points per 10 points of risk (SE 0.23, p = 0.009), meaning the benefit shrinks as risk rises.

**Q4 has a bigger effect (−2.0) than Q2 and Q3 (about −0.6). Isn't the pattern non-monotone?**
The middle fifths' intervals all overlap and include the overall effect; the differences among them are noise. The trend test summarizes the pattern across all five, and the clear contrast is best versus worst (5.9 points, p < 0.001).

**Isn't the worst fifth just a ceiling effect?**
Partly a fair worry: with 93% dead or dependent, there's little room on the absolute scale. But on the relative scale the worst fifth's risk ratio is 1.01 (0.99 to 1.02), which excludes the overall risk ratio of 0.97, while the best fifth's is 0.82. So they benefit less on both scales.

**Did you correct Q3 for multiple testing?**
Q3 is one pre-specified question with one pre-specified test, the trend, so no correction is needed. The random forest version is a robustness check, not a second test.

**Why does Q3 find heterogeneity when Q2 doesn't?**
Q2 tests six variables separately and pays for it with the Holm correction; each variable captures only part of a patient's risk. The prognosis index combines all 38 regressors into the one dimension that matters for the outcome, which is much more powerful. Consciousness, the borderline Q2 result, is one of the strongest predictors of prognosis, so the two results are consistent.

**Does this mean prognosis causes the difference in benefit?**
No. The index sorts patients; it doesn't tell us why the effect differs. Poor-prognosis patients may have larger, more severe strokes where aspirin can't prevent the damage, or more bleeding risk, but our data can't distinguish these.

**Should doctors withhold aspirin from high-risk patients?**
Not from this evidence alone. The worst fifth's interval includes small benefits, these are ITT effects, and the decision involves bleeding risk and other treatments. What it supports is that the expected benefit is concentrated in patients with better prognosis, which is useful for weighing benefit against bleeding risk.

**Did you check Q3 for death alone?**
No; Q3 uses the primary outcome only. That's a reasonable extension.

### Interpretation

**Is 1.5 percentage points clinically meaningful?**
It's a small relative reduction (about 2.5%), but the outcome is common and aspirin is cheap. Treating about 60 to 65 patients prevents one death or dependence at six months. Over the number of strokes each year, that's large.

**Does aspirin's bleeding risk show up in this estimate?**
Yes. The ITT effect is a net effect: harm from bleeding is already in the six-month outcome. A net benefit means benefits outweigh bleeding harms on average.

**Absolute or relative scale for "benefit less"?**
It matters. With the same relative effect for everyone, high-risk patients would gain more in absolute terms. We find the opposite: the best-prognosis patients gain more in absolute terms and the worst gain nothing on either scale.

### Code and reproducibility

**What code did you use?**
Our R scripts in `code/01` to `code/06`. Regression adjustment uses `lm` with `sandwich` standard errors; DML uses the DoubleML package with `mlr3` learners (`code/04_ipw_dml.R`); the prognosis index uses `glm` and `ranger` (`code/06_prognosis.R`).

**Can someone reproduce your results?**
Yes: run the six scripts in order from the repository root. All randomness uses fixed seeds (4140 plus the split number). Step 4 takes about 25 minutes; the others take seconds to a minute.

---

## Part 5: Numbers cheat sheet

**Sample**

| Quantity | Value |
|---|---|
| Full trial | 19,435 patients, 467 hospitals, 36 countries (our extract: 18,304 rows) |
| After cleaning | 18,301 (9,148 aspirin, 9,153 control) |
| Dead or dependent: all / control / aspirin | 63.0% / 63.8% / 62.2% |
| Dead: control / aspirin | 22.6% / 21.4% |
| Covariates | 20 → 42 columns → 38 regressors (Set 3) |
| Regressors in Sets 1 / 2 / 3 | 10 / 15 / 38 |
| Max SMD | 0.021 (atrial fibrillation) |
| Joint balance test | χ² = 16.3, 38 df, p = 0.999 |

**Q1: average effect (death or dependence, percentage points, SE)**

| Estimator | Set 1 | Set 2 | Set 3 |
|---|---|---|---|
| Difference in means | −1.62 (0.71), CI [−3.01, −0.22] | | |
| CRA | −1.71 (0.64) | −1.72 (0.64) | −1.53 (0.62) |
| IRA | −1.71 (0.64) | −1.72 (0.64) | −1.53 (0.62), p = 0.014 |
| IRA interaction test p | 0.26 | 0.61 | 0.07 |
| IPW (logit) | −1.71 (0.71) | −1.72 (0.71) | −1.53 (0.71) |
| DML logit | −1.77 (0.64) | −1.77 (0.63) | −1.56 (0.62) |
| DML lasso | −1.77 (0.64) | −1.77 (0.63) | −1.56 (0.62), p = 0.011 |
| DML random forest | −1.82 (0.64) | −1.89 (0.64) | −1.72 (0.63) |
| DML boosting | −1.76 (0.64) | −1.85 (0.64) | −1.60 (0.62) |

| Quantity | Value |
|---|---|
| SE reduction vs difference in means | 10 to 14% |
| Number needed to treat | about 60 to 65 (1 / 0.0153 ≈ 65; 1 / 0.0162 ≈ 62) |
| Relative reduction | 2 to 3% (risk ratio 0.975) |
| Death only: DIM | −1.20 (0.61), CI [−2.40, −0.00] |
| Death only: IRA Sets 1 / 2 / 3 | −1.28 / −1.27 / −1.16 (SE 0.55) |
| Death only: DML | −0.98 to −1.43 (SE 0.54 to 0.56); Set 3 CIs include zero |
| Outcome-model R², Set 3 | 0.253 logit and lasso, 0.251 boosting, 0.242 random forest |
| Cross-fitted propensity ranges, Set 3 | logit 0.33–0.65; lasso 0.50; random forest 0.30–0.73; boosting 0.28–0.76 |
| Propensity AUC (arm) / max weight | 0.48 to 0.49 / 3.9 |

**Q2: subgroups (lasso, Set 3; overall −1.57, SE 0.62)**

| Variable | Subgroup effects (pp) | Equal p | Holm |
|---|---|---|---|
| Age | <65 −1.50; 65–74 −3.06; 75–84 −1.01; 85+ +0.61 | 0.23 | 0.99 |
| Sex | female −0.73; male −2.31 | 0.20 | 0.99 |
| Atrial fibrillation | no −1.58; yes −1.52 | 0.97 | 1.00 |
| Stroke subtype | LACS −1.22; PACS −2.13; TACS −1.12; POCS/other −1.26 | 0.90 | 1.00 |
| Consciousness | alert −2.12 (CI −3.60 to −0.64); drowsy/unconscious +0.24 (−1.53 to +2.01) | 0.045 | 0.27 |
| Region | Europe −1.72; Oceania +2.24; rest of world −2.42 | 0.33 | 0.99 |

Untreated risk: alert 56%, drowsy or unconscious 89%. Consciousness for death alone: alert −1.86, drowsy +1.72, p = 0.02, Holm 0.11.

**Q3: prognosis index (cross-fit logit, 20 splits)**

| Fifth | Untreated risk | Effect (pp, 95% CI) | Risk ratio (95% CI) |
|---|---|---|---|
| 1 (best) | 30% | −5.47 (−8.36 to −2.58) | 0.82 (0.73 to 0.91) |
| 2 | 47% | −0.56 (−3.88 to 2.75) | 0.99 (0.92 to 1.06) |
| 3 | 66% | −0.65 (−3.77 to 2.47) | 0.99 (0.94 to 1.04) |
| 4 | 83% | −2.01 (−4.55 to 0.53) | 0.98 (0.95 to 1.01) |
| 5 (worst) | 93% | +0.56 (−1.08 to 2.21) | 1.01 (0.99 to 1.02) |

| Quantity | Value |
|---|---|
| Trend (logit, cross-fit) | +0.60 pp per 10 pp of risk, SE 0.23, p = 0.009 |
| Worst minus best fifth | 5.89 pp, p < 0.001 |
| Trend (random forest, cross-fit, 10 splits) | +0.70, p = 0.007 |
| AUC controls / treated, cross-fit logit | 0.79 / 0.80 |
| Naive random forest: best / riskiest fifths | +16.9 / −8.7, −12.5, −6.5 pp |
| Naive random forest AUC controls / treated | 0.93 / 0.80 |
| Naive logit trend | +0.46, p = 0.04 (AUC 0.80 / 0.80) |

---

## Part 6: Weak spots and how to handle them

- **Death alone is weaker.** The unadjusted CI only just excludes zero, and the DML CIs with all covariates reach zero. Lead with the composite outcome; say death "points the same way."
- **The consciousness result doesn't survive correction** (0.045 → 0.27). Present it as a hypothesis that motivates Q3, never as a finding.
- **Minimization details.** We know the IST used minimization but haven't confirmed its factors. Don't name them unless you've checked the Lancet methods.
- **Open trial.** Dependence is partly a judgment, and assessors may have known the treatment. Death is objective and agrees in direction.
- **Extract, not the full trial.** 18,304 of 19,435 patients; we don't know why the rest are missing. Balance in our sample is excellent.
- **No compliance data,** so only ITT.
- **Limited power for subgroups.** Differences under about 3.6 points between halves of the sample are hard to detect.
- **Q3 isn't causal about prognosis,** and it uses the primary outcome only.
- **42 columns vs 38 regressors** (slides 2 to 4): 42 is every category, 38 after dropping one baseline per categorical variable. Have the answer ready.
- **The charts use Helvetica Neue** while the slide text uses Inter; on some machines they may look slightly different.

---

## Part 7: Presentation-day checklist

- Open the deck on the presenting computer and click through every slide: check for text running outside its box (especially slides 3, 5, 7 and 8) and for font substitution if Inter or Space Grotesk isn't installed.
- Export a PDF as a backup (File › Export › PDF) and bring it on a USB stick or in email.
- Rehearse the handover at the end of slide 8.
- Time a full run. If over the limit, shorten slides 5 and 10 as described at the top of Part 1.
- Optional: check the IST minimization factors in the 1997 Lancet methods section.

---

### Variable glossary

| Variable | Meaning |
|---|---|
| `RXASP` | Assigned to aspirin (Y/N): the treatment |
| `OCCODE` | Six-month outcome: 1 dead, 2 dependent, 3 not recovered, 4 recovered |
| `RDELAY` | Hours from symptom onset to randomization |
| `RCONSC` | Consciousness: F fully alert, D drowsy, U unconscious |
| `SEX`, `AGE` | Sex; age in years |
| `RSLEEP` | Symptoms noticed on waking |
| `RATRIAL` | Atrial fibrillation |
| `RCT`, `RVISINF` | CT before randomization; infarct visible on CT |
| `RASP3` | Aspirin within 3 days before randomization |
| `RSBP` | Systolic blood pressure (mmHg) |
| `RDEF1–8` | Neurological deficits (Y / N / C = can't assess) |
| `STYPE` | Stroke subtype: TACS, PACS, LACS, POCS, OTH |
| `REGION` | World region of the hospital |

### References

- Abadie, A., Athey, S., Imbens, G. and Wooldridge, J. (2023). When should you adjust standard errors for clustering? *Quarterly Journal of Economics*.
- Abadie, A., Chingos, M. and West, M. (2018). Endogenous stratification in randomized experiments. *Review of Economics and Statistics*.
- Chernozhukov, V. et al. (2018). Double/debiased machine learning for treatment and structural parameters. *Econometrics Journal*.
- Freedman, D. (2008). On regression adjustments to experimental data. *Advances in Applied Mathematics*.
- Hirano, K., Imbens, G. and Ridder, G. (2003). Efficient estimation of average treatment effects using the estimated propensity score. *Econometrica*.
- International Stroke Trial Collaborative Group (1997). The International Stroke Trial (IST): a randomised trial of aspirin, subcutaneous heparin, both, or neither among 19,435 patients with acute ischaemic stroke. *The Lancet* 349: 1569–1581.
