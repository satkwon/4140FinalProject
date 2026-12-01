# Step 4: IPW and double/debiased machine learning (DML) across control sets
# and machine learners.
# Run from the repository root:
#   Rscript code/04_ipw_dml.R            # full run, about 25 minutes
#   QUICK=1 Rscript code/04_ipw_dml.R    # smoke test: 1 split, small forests, Set 1 only
# Requires: DoubleML, mlr3, mlr3learners, data.table, glmnet, ranger, xgboost
#
# Part A  IPW with a logit propensity score (Hajek, normalized weights).
# Part B  DML with the DoubleML package: the interactive regression model (IRM),
#         whose ATE score is the doubly robust AIPW score, with 5-fold
#         cross-fitting, four learners (logit, lasso, random forest, boosting),
#         each control set, and 5 random sample splits combined by the median
#         rule (Chernozhukov et al. 2018).
#
# Writes output/tables/ipw_dml.{csv,md}, output/tables/dml_learner_fit.csv,
# output/aipw_scores.rds (each patient's AIPW score, used by
# code/05_subgroups.R), output/tables/propensity_scores.csv and three figures
# in output/figures/.
suppressPackageStartupMessages({
  library(DoubleML); library(mlr3); library(mlr3learners); library(data.table)
})
lgr::get_logger("mlr3")$set_threshold("warn")

QUICK  <- nzchar(Sys.getenv("QUICK"))
N_REP  <- if (QUICK) 1 else 5      # random sample splits
K      <- 5                        # cross-fitting folds
TREES  <- if (QUICK) 100 else 500
TRIM   <- 0.01                     # propensity trimming (never binds: estimates are near 0.5)

df <- read.csv("data/processed/ist_clean2.csv", stringsAsFactors = FALSE)
n  <- nrow(df)
D  <- df$D
outcomes <- c("Death or dependence" = "Y_dead_dep", "Death only" = "Y_dead")

# ---- control sets (same definitions as code/02_regression_adjustment.R) ------
drop_ref <- function(cols) cols[-which.max(colSums(df[cols]))]
grp <- function(prefix) {
  cols <- grep(paste0("^", prefix, "_"), names(df), value = TRUE)
  drop_ref(setdiff(cols, paste0(prefix, "_grp")))
}
S1 <- c("AGE", "male", "RSBP", "RATRIAL", grp("RCONSC"), grp("STYPE"))
S2 <- c(S1, "RDELAY", "RSLEEP", "RASP3", grp("CT_status"))
S3 <- c(S2, grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), grp("REGION"))
sets <- list("Set 1" = S1, "Set 2" = S2, "Set 3" = S3)
if (QUICK) sets <- sets["Set 1"]

# ---- Part A: IPW --------------------------------------------------------------
# Normalized (Hajek) IPW with a logit propensity score fit on the full sample.
# The SE treats the propensity score as known; with an estimated score the true
# SE is slightly smaller (Hirano, Imbens and Ridder 2003), so this is conservative.
est_ipw <- function(y, X) {
  Xm <- as.matrix(df[X]); storage.mode(Xm) <- "double"
  e <- fitted(glm(D ~ Xm, family = binomial()))
  w1 <- D / e; w0 <- (1 - D) / (1 - e)
  mu1 <- sum(w1 * y) / sum(w1); mu0 <- sum(w0 * y) / sum(w0)
  psi <- w1 * (y - mu1) / mean(w1) - w0 * (y - mu0) / mean(w0)
  c(est = mu1 - mu0, se = sd(psi) / sqrt(n))
}

# ---- Part B: DML with the DoubleML package -----------------------------------
# Learners (mlr3) with hyperparameters fixed in advance rather than tuned, to
# keep the comparison across learners transparent. All are classifiers that
# return P(y = 1 | X), for both the outcome models and the propensity score.
learners <- list(
  "Logit"         = function() lrn("classif.log_reg", predict_type = "prob"),
  "Lasso"         = function() lrn("classif.cv_glmnet", s = "lambda.min", nfolds = 5, predict_type = "prob"),
  "Random forest" = function() lrn("classif.ranger", num.trees = TREES, min.node.size = 20, predict_type = "prob"),
  "Boosting"      = function() lrn("classif.xgboost", nrounds = 300, eta = 0.05, max_depth = 3,
                                   subsample = 0.8, colsample_bytree = 0.8, min_child_weight = 10,
                                   nthread = 1, predict_type = "prob")
)

rows <- list(); fitrows <- list()
scores <- list()   # scores[[outcome]][[set]][[learner]] = n x N_REP matrix of AIPW scores
props  <- list()   # props[[set]][[learner]] = cross-fitted P(D = 1 | X), first split
add <- function(...) rows[[length(rows) + 1]] <<- data.frame(..., stringsAsFactors = FALSE)

for (o in names(outcomes)) {
  y <- df[[outcomes[[o]]]]
  d1 <- y[D == 1]; d0 <- y[D == 0]
  add(outcome = o, method = "Diff. in means", set = "None", learner = "",
      est = mean(d1) - mean(d0), se = sqrt(var(d1) / length(d1) + var(d0) / length(d0)))
  for (s in names(sets)) {
    r <- est_ipw(y, sets[[s]])
    add(outcome = o, method = "IPW", set = s, learner = "Logit", est = r[["est"]], se = r[["se"]])
  }
}

t0 <- Sys.time()
for (s in names(sets)) for (lname in names(learners)) for (o in names(outcomes)) {
  cat(sprintf("[%5.1f min] DoubleML  %s  %-13s  %s\n",
              as.numeric(difftime(Sys.time(), t0, units = "mins")), s, lname, o))
  y <- df[[outcomes[[o]]]]
  dt <- as.data.table(df[c(outcomes[[o]], "D", sets[[s]])])
  dml_data <- DoubleMLData$new(dt, y_col = outcomes[[o]], d_cols = "D", x_cols = sets[[s]])
  set.seed(4140)                      # same folds for every set, learner and outcome
  irm <- DoubleMLIRM$new(dml_data, ml_g = learners[[lname]](), ml_m = learners[[lname]](),
                         n_folds = K, n_rep = N_REP, score = "ATE", trimming_threshold = TRIM)
  irm$fit(store_predictions = TRUE)
  add(outcome = o, method = "DML-AIPW", set = s, learner = lname,
      est = irm$coef[[1]], se = irm$se[[1]])

  # Each patient's AIPW score: psi_b, since the ATE score is psi_b - theta.
  scores[[o]][[s]][[lname]] <- matrix(irm$psi_b[, , 1], nrow = n)
  m  <- irm$predictions$ml_m[, , 1, drop = FALSE]
  g0 <- irm$predictions$ml_g0[, , 1, drop = FALSE]
  g1 <- irm$predictions$ml_g1[, , 1, drop = FALSE]
  if (o == names(outcomes)[1]) props[[s]][[lname]] <- m[, 1, 1]
  # out-of-fold fit of the outcome model for each patient's own arm: Brier
  # score and the share of outcome variance it explains
  for (r in seq_len(N_REP)) {
    g_obs <- ifelse(D == 1, g1[, r, 1], g0[, r, 1])
    fitrows[[length(fitrows) + 1]] <- data.frame(
      outcome = o, set = s, learner = lname, rep = r,
      brier = mean((y - g_obs)^2), r2 = 1 - mean((y - g_obs)^2) / var(y),
      prop_min = min(m[, r, 1]), prop_max = max(m[, r, 1]))
  }
}
cat(sprintf("total time: %.1f min\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))

# ---- save ---------------------------------------------------------------------
res <- do.call(rbind, rows)
res$ci_lo <- res$est - 1.96 * res$se
res$ci_hi <- res$est + 1.96 * res$se
res$se_vs_dim <- res$se / ave(res$se, res$outcome, FUN = function(s) s[1])
fit <- aggregate(cbind(brier, r2, prop_min, prop_max) ~ outcome + set + learner,
                 data = do.call(rbind, fitrows), FUN = mean)
fit <- fit[order(fit$outcome, fit$set, fit$brier), ]

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)
write.csv(res, "output/tables/ipw_dml.csv", row.names = FALSE)
write.csv(fit, "output/tables/dml_learner_fit.csv", row.names = FALSE)
saveRDS(list(scores = scores, fit = fit, n_rep = N_REP, folds = K), "output/aipw_scores.rds")
s_last <- names(sets)[length(sets)]
write.csv(do.call(rbind, lapply(names(learners), function(l)
  data.frame(set = s_last, learner = l, D = D, pscore = round(props[[s_last]][[l]], 5)))),
  "output/tables/propensity_scores.csv", row.names = FALSE)

# ---- markdown summary (percentage points) ------------------------------------
cell <- function(sub) if (nrow(sub) == 0) "" else sprintf("%.2f (%.2f)", 100 * sub$est, 100 * sub$se)
pick <- function(o, m, s, l) res[res$outcome == o & res$method == m & res$set == s & res$learner == l, ]
md <- c("Estimates in percentage points, robust SE in parentheses. Negative = aspirin lowers the bad-outcome rate.",
        sprintf("DML: DoubleML interactive regression model (AIPW score), %d folds, median over %d sample splits.", K, N_REP), "")
for (o in names(outcomes)) {
  md <- c(md, paste0("### ", o), "",
          sprintf("Difference in means: %s", cell(pick(o, "Diff. in means", "None", ""))), "",
          "| Set | Learner | DML (AIPW) | IPW (logit) |", "|---|---|---|---|")
  for (s in names(sets)) for (l in names(learners)) {
    md <- c(md, sprintf("| %s | %s | %s | %s |", s, l, cell(pick(o, "DML-AIPW", s, l)),
                        if (l == "Logit") cell(pick(o, "IPW", s, "Logit")) else ""))
  }
  md <- c(md, "")
}
md <- c(md, "### Out-of-fold fit of the outcome model, death or dependence", "",
        "| Set | Learner | Brier score | R² | Propensity range |", "|---|---|---|---|---|")
for (i in which(fit$outcome == "Death or dependence")) {
  md <- c(md, sprintf("| %s | %s | %.4f | %.3f | %.2f to %.2f |", fit$set[i], fit$learner[i],
                      fit$brier[i], fit$r2[i], fit$prop_min[i], fit$prop_max[i]))
}
writeLines(md, "output/tables/ipw_dml.md")
writeLines(md)

# ---- figure 1: DML estimates for the primary outcome -------------------------
o <- "Death or dependence"
f <- res[res$outcome == o & res$method == "DML-AIPW", ]
f <- f[order(match(f$set, names(sets)), match(f$learner, names(learners))), ]
dim_row <- res[res$outcome == o & res$method == "Diff. in means", ]
ypos <- rev(seq_len(nrow(f)) + rep(seq_along(sets) - 1, each = length(learners)))
png("output/figures/dml_estimates.png", width = 1800, height = 1300, res = 220)
par(mar = c(4.5, 10, 2.5, 1))
xl <- range(100 * c(f$ci_lo, f$ci_hi, dim_row$ci_lo, dim_row$ci_hi, 0))
plot(100 * f$est, ypos, type = "n", xlim = xl, yaxt = "n", ylab = "",
     xlab = "Effect of aspirin on death or dependence (percentage points)",
     main = "DML (AIPW) estimates by control set and learner")
rect(100 * dim_row$ci_lo, -10, 100 * dim_row$ci_hi, 100, col = adjustcolor("grey", 0.25), border = NA)
abline(v = 100 * dim_row$est, col = "grey40")
abline(v = 0, lty = 2, col = "grey50")
segments(100 * f$ci_lo, ypos, 100 * f$ci_hi, ypos)
points(100 * f$est, ypos, pch = 19)
axis(2, at = ypos, labels = paste(f$set, f$learner, sep = " · "), las = 1, cex.axis = 0.7)
legend("topright", c("DML ± 95% CI", "Diff. in means ± 95% CI"), pch = c(19, 15),
       col = c("black", "grey70"), cex = 0.7, bg = "white")
invisible(dev.off())

# ---- figure 2: overlap check, cross-fitted propensity scores by arm ----------
# Lab 5 / Note 4: compare the distribution of estimated propensity scores in the
# two arms. The assignment mechanism is not documented in our data, so the
# score is estimated; scores near 0.5 everywhere indicate near-random assignment.
png("output/figures/propensity_overlap.png", width = 2000, height = 1400, res = 220)
par(mfrow = c(2, 2), mar = c(4, 4, 2.5, 1))
brk <- seq(0, 1, by = 0.02)
for (lname in names(learners)) {
  m <- props[[s_last]][[lname]]
  h1 <- hist(m[D == 1], breaks = brk, plot = FALSE); h0 <- hist(m[D == 0], breaks = brk, plot = FALSE)
  plot(h0, freq = FALSE, col = adjustcolor("#1f77b4", 0.5), border = NA,
       ylim = c(0, max(h0$density, h1$density)), xlim = c(0, 1),
       main = paste0(lname, " (", s_last, ")"), xlab = "Estimated P(aspirin | X)", ylab = "Density")
  plot(h1, freq = FALSE, col = adjustcolor("#ff7f0e", 0.5), border = NA, add = TRUE)
  abline(v = 0.5, lty = 2)
}
legend("topright", c("Control", "Aspirin"), fill = adjustcolor(c("#1f77b4", "#ff7f0e"), 0.5),
       border = NA, cex = 0.8, bg = "white")
invisible(dev.off())

# ---- figure 3: distribution of the AIPW score --------------------------------
# Each patient's score is a noisy estimate of their own treatment effect; its
# mean is the ATE. No extreme values means no patient dominates the estimate.
psi <- rowMeans(scores[[o]][[s_last]][["Lasso"]])
png("output/figures/aipw_scores.png", width = 1800, height = 1100, res = 220)
par(mar = c(4.5, 4, 2.5, 1))
hist(100 * psi, breaks = 80, col = "grey70", border = NA, freq = FALSE,
     main = paste0("AIPW scores, death or dependence (lasso, ", s_last, ")"),
     xlab = "Patient-level AIPW score (percentage points)", ylab = "Density")
abline(v = 100 * mean(psi), col = "#d62728", lwd = 2)
legend("topright", sprintf("Mean = %.2f pp", 100 * mean(psi)), col = "#d62728", lwd = 2,
       cex = 0.8, bg = "white")
invisible(dev.off())
