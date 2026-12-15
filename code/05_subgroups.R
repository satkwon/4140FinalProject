# Step 5: subgroup average treatment effects from the AIPW scores.
# Run from the repository root, after code/04_ipw_dml.R:
#   Rscript code/05_subgroups.R
# Requires: sandwich. Reads output/aipw_scores.rds written by Step 4.
#
# Method: each patient's cross-fitted AIPW score psi_i (Step 4) has
# E[psi_i | X_i] = tau(X_i), the conditional treatment effect. So the average of
# psi over the patients in a subgroup estimates that subgroup's ATE, with
# SE = sd(psi) / sqrt(n_g). Subgroups are the six pre-specified in
# code/01_clean_data.R; all of them are in control Set 3, so the outcome models
# already adjust for them.
#
# To ask whether the effect differs across a variable's levels, we test that
# all subgroup ATEs are equal: a robust Wald test from regressing psi on the
# subgroup dummies. Six variables means six tests, so p-values are also Holm-
# adjusted. A subgroup being significant while another is not is NOT evidence
# that their effects differ; only the equality test speaks to that.
#
# Primary outcome only (death or dependence). Writes output/tables/subgroups.{csv,md}
# and output/tables/subgroups_by_learner.csv; the chart is drawn by
# presentation/make_pptx_charts.py.
library(sandwich)

df <- read.csv("data/processed/ist_clean2.csv", stringsAsFactors = FALSE)
sc <- readRDS("output/aipw_scores.rds")
outcomes <- c("Death or dependence" = "Y_dead_dep")

# ---- main specification (fixed before looking at subgroup results) -----------
# Set 3, because it contains every subgroup variable. Lasso, because it ties for
# the best out-of-fold Brier score and its estimated propensity scores are stable,
# all close to 0.5.
# The other three learners are reported as a robustness check.
MAIN_SET <- "Set 3"
MAIN_LEARNER <- "Lasso"
learners <- names(sc$scores[[1]][[MAIN_SET]])

# Each patient's score, averaged over the random sample splits of Step 4.
psi_for <- function(o, l) rowMeans(sc$scores[[o]][[MAIN_SET]][[l]])

# pre-specified subgroups
subgroups <- list(
  "Age" = list(var = "age_grp", levels = c("<65", "65-74", "75-84", "85+"),
               labels = c("Under 65", "65 to 74", "75 to 84", "85 and over")),
  "Sex" = list(var = "male", levels = c(0, 1), labels = c("Female", "Male")),
  "Atrial fibrillation" = list(var = "RATRIAL", levels = c(0, 1), labels = c("No", "Yes")),
  "Stroke subtype" = list(var = "STYPE_grp", levels = c("LACS", "PACS", "TACS", "POCS_OTH"),
               labels = c("Lacunar (LACS)", "Partial anterior (PACS)",
                          "Total anterior (TACS)", "Posterior or other (POCS, OTH)")),
  "Consciousness" = list(var = "alert", levels = c(1, 0), labels = c("Fully alert", "Drowsy or unconscious")),
  "Region" = list(var = "REGION_grp", levels = c("europe", "oceania", "other"),
               labels = c("Europe", "Oceania", "Rest of world"))
)

# Subgroup ATEs and the equality test for one variable.
by_subgroup <- function(psi, y, sg) {
  g <- factor(df[[sg$var]], levels = sg$levels, labels = sg$labels)
  est <- do.call(rbind, lapply(levels(g), function(l) {
    p <- psi[g == l]
    data.frame(level = l, n = length(p), est = mean(p), se = sd(p) / sqrt(length(p)),
               control_risk = mean(y[g == l & df$D == 0]))
  }))
  fit <- lm(psi ~ g)
  b <- coef(fit)[-1]; V <- vcovHC(fit, type = "HC2")[-1, -1, drop = FALSE]
  W <- as.numeric(t(b) %*% solve(V, b))
  list(est = est, p_equal = pchisq(W, df = length(b), lower.tail = FALSE))
}

run <- function(o, l) {
  psi <- psi_for(o, l); y <- df[[outcomes[[o]]]]
  out <- lapply(names(subgroups), function(v) {
    r <- by_subgroup(psi, y, subgroups[[v]])
    cbind(outcome = o, learner = l, variable = v, r$est, p_equal = r$p_equal)
  })
  res <- do.call(rbind, out)
  # Holm adjustment across the six variables (one p-value per variable)
  pv <- tapply(res$p_equal, res$variable, `[`, 1)
  res$p_holm <- p.adjust(pv, method = "holm")[res$variable]
  res
}

main <- do.call(rbind, lapply(names(outcomes), run, l = MAIN_LEARNER))
main$ci_lo <- main$est - 1.96 * main$se
main$ci_hi <- main$est + 1.96 * main$se
rob <- do.call(rbind, lapply(names(outcomes), function(o) do.call(rbind, lapply(learners, run, o = o))))

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(main, "output/tables/subgroups.csv", row.names = FALSE)
write.csv(rob, "output/tables/subgroups_by_learner.csv", row.names = FALSE)

# markdown summary 
overall <- sapply(names(outcomes), function(o) {
  p <- psi_for(o, MAIN_LEARNER); c(est = mean(p), se = sd(p) / sqrt(length(p)))
})
md <- c(sprintf("AIPW scores from %s, %s, averaged over %d sample splits. Effects in percentage points (negative = aspirin lowers the bad-outcome rate).",
                MAIN_LEARNER, MAIN_SET, sc$n_rep),
        "\"Equal p\": robust Wald test that all of the variable's subgroup effects are equal; \"Holm\": adjusted for the six variables tested.", "")
for (o in names(outcomes)) {
  md <- c(md, paste0("### ", o), "",
          sprintf("Overall: %.2f (SE %.2f)", 100 * overall["est", o], 100 * overall["se", o]), "",
          "| Variable | Subgroup | N | Control risk | Effect (pp) | 95% CI | Equal p | Holm |",
          "|---|---|---|---|---|---|---|---|")
  m <- main[main$outcome == o, ]
  for (i in seq_len(nrow(m))) {
    first <- i == 1 || m$variable[i] != m$variable[i - 1]
    md <- c(md, sprintf("| %s | %s | %s | %.1f%% | %.2f (%.2f) | [%.2f, %.2f] | %s | %s |",
      if (first) m$variable[i] else "", m$level[i], format(m$n[i], big.mark = ","),
      100 * m$control_risk[i], 100 * m$est[i], 100 * m$se[i], 100 * m$ci_lo[i], 100 * m$ci_hi[i],
      if (first) sprintf("%.3f", m$p_equal[i]) else "", if (first) sprintf("%.3f", m$p_holm[i]) else ""))
  }
  md <- c(md, "")
}
md <- c(md, "### Robustness: equality-test p-values by learner (death or dependence)", "",
        paste0("| Variable | ", paste(learners, collapse = " | "), " |"),
        paste0("|---|", paste(rep("---", length(learners)), collapse = "|"), "|"))
for (v in names(subgroups)) {
  r <- rob[rob$outcome == "Death or dependence" & rob$variable == v, ]
  md <- c(md, paste0("| ", v, " | ", paste(sprintf("%.3f", sapply(learners, function(l) r$p_equal[r$learner == l][1])),
                                           collapse = " | "), " |"))
}
writeLines(md, "output/tables/subgroups.md")
writeLines(md)
