# Step 4: IPW and double/debiased machine learning (DML) across control sets
# and machine learners.
# Run from the repository root:
#   Rscript code/04_ipw_dml.R            # full run, about 12 minutes
#   QUICK=1 Rscript code/04_ipw_dml.R    # smoke test: 1 split, small forests, Set 1 only
# Requires: glmnet, ranger, xgboost, DoubleML, mlr3, mlr3learners, data.table
#
# Part A  IPW with a logit propensity score (Hajek, normalized weights).
# Part B  DML written by hand (no DoubleML package): the AIPW (doubly robust)
#         score with 5-fold cross-fitting, four learners (logit, lasso, random
#         forest, boosting), each control set, several random sample splits.
# Part C  The same AIPW model through the DoubleML package, as a check that the
#         hand-written code reproduces the package.
#
# Writes output/tables/ipw_dml.{csv,md}, output/tables/dml_learner_fit.csv,
# output/aipw_scores.rds (each patient's AIPW score, used by
# code/05_subgroups.R) and three figures in output/figures/.
suppressPackageStartupMessages({
  library(glmnet); library(ranger); library(xgboost)
  library(DoubleML); library(mlr3); library(mlr3learners); library(data.table)
})
lgr::get_logger("mlr3")$set_threshold("warn")

QUICK  <- nzchar(Sys.getenv("QUICK"))
N_REP  <- if (QUICK) 1 else 5      # random sample splits for the hand-written DML
N_REP_PKG <- 1                     # DoubleML is a check only, one split is enough
K      <- 5                        # cross-fitting folds
TREES  <- if (QUICK) 100 else 500
TRIM   <- 0.01                     # propensity trimming (never binds: P(D=1) ~ 0.5)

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
xmat <- function(X) { m <- as.matrix(df[X]); storage.mode(m) <- "double"; m }

# ---- Part A: IPW --------------------------------------------------------------
# Normalized (Hajek) IPW with a logit propensity score fit on the full sample.
# The SE treats the propensity score as known; with an estimated score the true
# SE is slightly smaller (Hirano, Imbens and Ridder 2003), so this is conservative.
est_ipw <- function(y, X) {
  e <- fitted(glm(D ~ xmat(X), family = binomial()))
  w1 <- D / e; w0 <- (1 - D) / (1 - e)
  mu1 <- sum(w1 * y) / sum(w1); mu0 <- sum(w0 * y) / sum(w0)
  psi <- w1 * (y - mu1) / mean(w1) - w0 * (y - mu0) / mean(w0)
  c(est = mu1 - mu0, se = sd(psi) / sqrt(n))
}

# ---- Part B: DML by hand ------------------------------------------------------
# Each learner takes training data (X, y with y in {0,1}) and returns predicted
# probabilities P(y = 1 | X) for new rows. Hyperparameters are fixed in advance
# rather than tuned, to keep the comparison across learners transparent.
learners <- list(
  "Logit" = function(X, y, Xnew) {
    b <- glm.fit(cbind(1, X), y, family = binomial())$coefficients
    b[is.na(b)] <- 0                       # a dummy with no variation in a fold
    plogis(drop(cbind(1, Xnew) %*% b))
  },
  "Lasso" = function(X, y, Xnew) {
    fit <- cv.glmnet(X, y, family = "binomial", nfolds = 5)
    drop(predict(fit, Xnew, s = "lambda.min", type = "response"))
  },
  "Random forest" = function(X, y, Xnew) {
    fit <- ranger(x = X, y = factor(y, levels = 0:1), probability = TRUE,
                  num.trees = TREES, min.node.size = 20, seed = 1)
    predict(fit, Xnew)$predictions[, "1"]
  },
  "Boosting" = function(X, y, Xnew) {
    fit <- xgb.train(
      params = list(objective = "binary:logistic", learning_rate = 0.05,
                    max_depth = 3, subsample = 0.8, colsample_bytree = 0.8,
                    min_child_weight = 10, nthread = 1),
      data = xgb.DMatrix(X, label = y), nrounds = 300, verbose = 0)
    predict(fit, xgb.DMatrix(Xnew))
  }
)

# Cross-fitting: every nuisance prediction for patient i comes from a model that
# was trained without patient i, so overfitting cannot leak into the score.
#   m(X)    = P(D = 1 | X)            propensity score
#   g_d(X)  = E[Y | D = d, X]         outcome model in each arm
crossfit <- function(X, learn, folds) {
  m <- numeric(n)
  pred <- lapply(outcomes, function(.) list(g0 = numeric(n), g1 = numeric(n)))
  for (k in seq_len(K)) {
    tr <- folds != k; te <- folds == k
    m[te] <- learn(X[tr, ], D[tr], X[te, ])
    for (o in names(outcomes)) {
      y <- df[[outcomes[[o]]]]
      t1 <- tr & D == 1; t0 <- tr & D == 0
      pred[[o]]$g1[te] <- learn(X[t1, ], y[t1], X[te, ])
      pred[[o]]$g0[te] <- learn(X[t0, ], y[t0], X[te, ])
    }
  }
  list(m = m, pred = pred)
}

# AIPW (doubly robust) score for the ATE, as in Lab 7:
#   psi_i = g1(X_i) - g0(X_i) + D_i (Y_i - g1(X_i)) / m(X_i)
#                             - (1 - D_i)(Y_i - g0(X_i)) / (1 - m(X_i))
# theta = mean(psi), SE = sd(psi) / sqrt(n). The mean of psi within a subgroup
# estimates that subgroup's ATE, which code/05_subgroups.R uses.
aipw_score <- function(y, m, g0, g1) {
  m <- pmin(pmax(m, TRIM), 1 - TRIM)
  g1 - g0 + D * (y - g1) / m - (1 - D) * (y - g0) / (1 - m)
}
# Combine estimates over random splits with the median rule of Chernozhukov et
# al. (2018): the SE adds the spread of estimates across splits.
median_agg <- function(est, se) {
  theta <- median(est)
  c(est = theta, se = sqrt(median(se^2 + (est - theta)^2)))
}

rows <- list(); fitrows <- list()
scores <- list()   # scores[[outcome]][[set]][[learner]] = n x N_REP matrix of psi
props  <- list()   # props[[set]][[learner]] = cross-fitted m(X) from the first split
add <- function(...) rows[[length(rows) + 1]] <<- data.frame(..., stringsAsFactors = FALSE)

for (o in names(outcomes)) {
  y <- df[[outcomes[[o]]]]
  d1 <- y[D == 1]; d0 <- y[D == 0]
  add(outcome = o, method = "Diff. in means", impl = "", set = "None", learner = "",
      est = mean(d1) - mean(d0), se = sqrt(var(d1) / length(d1) + var(d0) / length(d0)))
  for (s in names(sets)) {
    r <- est_ipw(y, sets[[s]])
    add(outcome = o, method = "IPW", impl = "hand", set = s, learner = "Logit",
        est = r[["est"]], se = r[["se"]])
  }
}

t0 <- Sys.time()
for (s in names(sets)) {
  X <- xmat(sets[[s]])
  for (lname in names(learners)) {
    cat(sprintf("[%5.1f min] hand DML  %s  %-13s", as.numeric(difftime(Sys.time(), t0, units = "mins")), s, lname))
    for (o in names(outcomes)) scores[[o]][[s]][[lname]] <- matrix(NA_real_, n, N_REP)
    for (r in seq_len(N_REP)) {
      set.seed(4140 + r)                   # same folds for every set and learner
      folds <- sample(rep(seq_len(K), length.out = n))
      cf <- crossfit(X, learners[[lname]], folds)
      if (r == 1) props[[s]][[lname]] <- cf$m
      for (o in names(outcomes)) {
        y <- df[[outcomes[[o]]]]; p <- cf$pred[[o]]
        scores[[o]][[s]][[lname]][, r] <- aipw_score(y, cf$m, p$g0, p$g1)
        # out-of-fold fit of the outcome model for each patient's own arm:
        # Brier score and the share of outcome variance it explains
        g_obs <- ifelse(D == 1, p$g1, p$g0)
        fitrows[[length(fitrows) + 1]] <- data.frame(
          outcome = o, set = s, learner = lname, rep = r,
          brier = mean((y - g_obs)^2), r2 = 1 - mean((y - g_obs)^2) / var(y),
          prop_min = min(cf$m), prop_max = max(cf$m))
      }
    }
    for (o in names(outcomes)) {
      psi <- scores[[o]][[s]][[lname]]
      a <- median_agg(colMeans(psi), apply(psi, 2, sd) / sqrt(n))
      add(outcome = o, method = "DML-AIPW", impl = "hand", set = s, learner = lname,
          est = a[["est"]], se = a[["se"]])
    }
    cat(" done\n")
  }
}

# ---- Part C: DoubleML package -------------------------------------------------
# Same learners and hyperparameters, through DoubleML's interactive regression
# model (IRM), whose ATE score is the AIPW score above.
xgb_par <- list(nrounds = 300, eta = 0.05, max_depth = 3, subsample = 0.8,
                colsample_bytree = 0.8, min_child_weight = 10, nthread = 1)
pkg_learner <- list(
  "Logit"         = function() lrn("classif.log_reg", predict_type = "prob"),
  "Lasso"         = function() lrn("classif.cv_glmnet", s = "lambda.min", nfolds = 5, predict_type = "prob"),
  "Random forest" = function() lrn("classif.ranger", num.trees = TREES, min.node.size = 20, predict_type = "prob"),
  "Boosting"      = function() do.call(lrn, c(list("classif.xgboost", predict_type = "prob"), xgb_par))
)

for (s in names(sets)) for (lname in names(pkg_learner)) for (o in names(outcomes)) {
  cat(sprintf("[%5.1f min] DoubleML  %s  %-13s  %s\n", as.numeric(difftime(Sys.time(), t0, units = "mins")), s, lname, o))
  dt <- as.data.table(df[c(outcomes[[o]], "D", sets[[s]])])
  dml_data <- DoubleMLData$new(dt, y_col = outcomes[[o]], d_cols = "D", x_cols = sets[[s]])
  set.seed(4140)
  irm <- DoubleMLIRM$new(dml_data, ml_g = pkg_learner[[lname]](), ml_m = pkg_learner[[lname]](),
                         n_folds = K, n_rep = N_REP_PKG, score = "ATE", trimming_threshold = TRIM)
  irm$fit()
  add(outcome = o, method = "DML-AIPW", impl = "DoubleML", set = s, learner = lname,
      est = irm$coef[[1]], se = irm$se[[1]])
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
saveRDS(list(scores = scores, fit = fit, n_rep = N_REP, folds = K),
        "output/aipw_scores.rds")

# ---- markdown summary (percentage points) ------------------------------------
cell <- function(sub) if (nrow(sub) == 0) "" else sprintf("%.2f (%.2f)", 100 * sub$est, 100 * sub$se)
pick <- function(o, m, i, s, l) res[res$outcome == o & res$method == m & res$impl == i & res$set == s & res$learner == l, ]
md <- c("Estimates in percentage points, robust SE in parentheses. Negative = aspirin lowers the bad-outcome rate.", "")
for (o in names(outcomes)) {
  md <- c(md, paste0("### ", o), "",
          sprintf("Difference in means: %s", cell(pick(o, "Diff. in means", "", "None", ""))), "",
          "| Set | Learner | AIPW (hand) | AIPW (DoubleML) | IPW (logit) |",
          "|---|---|---|---|---|")
  for (s in names(sets)) for (l in names(learners)) {
    md <- c(md, sprintf("| %s | %s | %s | %s | %s |", s, l,
      cell(pick(o, "DML-AIPW", "hand", s, l)), cell(pick(o, "DML-AIPW", "DoubleML", s, l)),
      if (l == "Logit") cell(pick(o, "IPW", "hand", s, "Logit")) else ""))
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

# ---- figure 1: hand-written AIPW estimates for the primary outcome -----------
o <- "Death or dependence"
f <- res[res$outcome == o & res$impl == "hand" & res$method == "DML-AIPW", ]
f <- f[order(match(f$set, names(sets)), match(f$learner, names(learners))), ]
dim_row <- res[res$outcome == o & res$method == "Diff. in means", ]
ypos <- rev(seq_len(nrow(f)) + rep(seq_along(sets) - 1, each = length(learners)))
png("output/figures/dml_estimates.png", width = 1800, height = 1300, res = 220)
par(mar = c(4.5, 10, 2.5, 1))
xl <- range(100 * c(f$ci_lo, f$ci_hi, dim_row$ci_lo, dim_row$ci_hi, 0))
plot(100 * f$est, ypos, type = "n", xlim = xl, yaxt = "n", ylab = "",
     xlab = "Effect of aspirin on death or dependence (percentage points)",
     main = "AIPW (DML) estimates by control set and learner")
rect(100 * dim_row$ci_lo, -10, 100 * dim_row$ci_hi, 100, col = adjustcolor("grey", 0.25), border = NA)
abline(v = 100 * dim_row$est, col = "grey40")
abline(v = 0, lty = 2, col = "grey50")
segments(100 * f$ci_lo, ypos, 100 * f$ci_hi, ypos)
points(100 * f$est, ypos, pch = 19)
axis(2, at = ypos, labels = paste(f$set, f$learner, sep = " · "), las = 1, cex.axis = 0.7)
legend("topright", c("AIPW ± 95% CI", "Diff. in means ± 95% CI"), pch = c(19, 15),
       col = c("black", "grey70"), cex = 0.7, bg = "white")
invisible(dev.off())

# ---- figure 2: overlap check, cross-fitted propensity scores by arm ----------
# Lab 5 / Note 4: compare the distribution of estimated propensity scores in the
# two arms. The assignment mechanism is not documented in our data, so the
# score is estimated; scores near 0.5 everywhere indicate near-random assignment.
s_last <- names(sets)[length(sets)]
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
# Each patient's psi is a noisy estimate of their own treatment effect; its mean
# is the ATE. A distribution without extreme values shows that no patient
# dominates the estimate (no propensity scores near 0 or 1).
psi <- rowMeans(scores[[o]][[s_last]][["Lasso"]])
png("output/figures/aipw_scores.png", width = 1800, height = 1100, res = 220)
par(mar = c(4.5, 4, 2.5, 1))
hist(100 * psi, breaks = 80, col = "grey70", border = NA, freq = FALSE,
     main = paste0("AIPW scores, death or dependence (lasso, ", s_last, ")"),
     xlab = "Patient-level AIPW score (percentage points)", ylab = "Density")
abline(v = 100 * mean(psi), col = "#d62728", lwd = 2)
legend("topright", sprintf("Mean = ATE = %.2f pp", 100 * mean(psi)), col = "#d62728", lwd = 2,
       cex = 0.8, bg = "white")
invisible(dev.off())
