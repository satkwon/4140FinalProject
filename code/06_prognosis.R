# Step 6: prognosis index (Q3). Do patients with a worse untreated prognosis
# benefit less from aspirin?
# Run from the repository root:
#   Rscript code/06_prognosis.R
# Requires: sandwich, ranger.
#
# 1. Fit a model of the outcome on the Set 3 covariates using CONTROL patients
#    only, so it predicts each patient's risk without aspirin, Y(0).
# 2. Score every patient OUT OF FOLD: split patients into 5 folds; each fold is
#    scored by a model fit on the controls in the other four folds. Scoring the
#    controls with a model fit on their own outcomes would pull each control's
#    score toward its own outcome (endogenous stratification; Abadie, Chingos and
#    West 2018) and manufacture heterogeneity.
# 3. Sort patients into fifths of predicted risk (number of groups fixed in
#    advance).
# 4. Within each fifth, estimate the effect of aspirin (difference in means and
#    risk ratio). Test for a trend with a robust regression of Y on D, the risk
#    score and D x score.
# Steps 2-4 are repeated over random fold splits and combined with the median
# rule used for DML (Chernozhukov et al. 2018).
#
# The same index is also built NAIVELY (fit on all controls, then score those
# same controls) to show what endogenous stratification does, and with a random
# forest instead of a logit as a robustness check.
#
# Writes output/tables/prognosis.csv (effects by fifth), prognosis_tests.csv
# (trend tests, best-vs-worst gaps, AUCs) and prognosis.md.
suppressPackageStartupMessages({ library(sandwich); library(ranger) })

df <- read.csv("data/processed/ist_clean2.csv", stringsAsFactors = FALSE)
n <- nrow(df); D <- df$D; Y <- df$Y_dead_dep
K <- 5; Q <- 5
N_SPLIT <- c("Logit" = 20, "Random forest" = 10)

# ---- covariates: control Set 3 (same definition as code/02 and code/04) -------
drop_ref <- function(cols) cols[-which.max(colSums(df[cols]))]
grp <- function(prefix) {
  cols <- grep(paste0("^", prefix, "_"), names(df), value = TRUE)
  drop_ref(setdiff(cols, paste0(prefix, "_grp")))
}
S3 <- c("AGE", "male", "RSBP", "RATRIAL", grp("RCONSC"), grp("STYPE"),
        "RDELAY", "RSLEEP", "RASP3", grp("CT_status"),
        grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), grp("REGION"))
X <- as.matrix(df[S3]); storage.mode(X) <- "double"

# ---- prognosis models: fit on (X, y), predict P(y = 1) for Xnew -------------
models <- list(
  "Logit" = function(X, y, Xnew) {
    b <- glm.fit(cbind(1, X), y, family = binomial())$coefficients
    b[is.na(b)] <- 0
    plogis(drop(cbind(1, Xnew) %*% b))
  },
  "Random forest" = function(X, y, Xnew) {
    fit <- ranger(x = X, y = factor(y, levels = 0:1), probability = TRUE,
                  num.trees = 500, min.node.size = 20, seed = 1)
    predict(fit, Xnew)$predictions[, "1"]
  }
)

# Naive: fit on all controls, score everyone (controls are scored in-sample).
score_naive <- function(fit) fit(X[D == 0, ], Y[D == 0], X)
# Cross-fit: each fold is scored by a model fit on the other folds' controls.
score_crossfit <- function(fit, folds) {
  s <- numeric(n)
  for (k in seq_len(K)) {
    tr <- folds != k & D == 0
    s[folds == k] <- fit(X[tr, ], Y[tr], X[folds == k, ])
  }
  s
}

auc <- function(score, y) {         # Mann-Whitney AUC
  r <- rank(score); n1 <- sum(y == 1); n0 <- sum(y == 0)
  (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

# Everything we report for one score vector.
analyze <- function(score) {
  fifth <- cut(score, quantile(score, 0:Q / Q), include.lowest = TRUE, labels = FALSE)
  by_q <- do.call(rbind, lapply(seq_len(Q), function(q) {
    y1 <- Y[fifth == q & D == 1]; y0 <- Y[fifth == q & D == 0]
    p1 <- mean(y1); p0 <- mean(y0)
    data.frame(fifth = q, n = sum(fifth == q), control_risk = p0,
               est = p1 - p0, se = sqrt(var(y1) / length(y1) + var(y0) / length(y0)),
               log_rr = log(p1 / p0),
               se_log_rr = sqrt((1 - p1) / (length(y1) * p1) + (1 - p0) / (length(y0) * p0)))
  }))
  # trend: change in the effect per 10 percentage points of predicted risk
  fit <- lm(Y ~ D * I(score / 0.1))
  V <- vcovHC(fit, type = "HC2")
  term <- "D:I(score/0.1)"
  gap <- by_q$est[Q] - by_q$est[1]
  tests <- c(trend = coef(fit)[[term]], trend_se = sqrt(V[term, term]),
             gap = gap, gap_se = sqrt(by_q$se[Q]^2 + by_q$se[1]^2),
             auc_control = auc(score[D == 0], Y[D == 0]),
             auc_treated = auc(score[D == 1], Y[D == 1]))
  list(by_q = by_q, tests = tests)
}

median_agg <- function(est, se) {
  theta <- median(est)
  c(est = theta, se = sqrt(median(se^2 + (est - theta)^2)))
}

fifths <- list(); tests <- list()
for (m in names(models)) {
  cat("prognosis index:", m, "\n")
  # naive (one fit, no randomness in the split)
  a <- analyze(score_naive(models[[m]]))
  fifths[[length(fifths) + 1]] <- cbind(model = m, scoring = "Naive", a$by_q)
  tests[[length(tests) + 1]] <- data.frame(model = m, scoring = "Naive", t(a$tests))
  # cross-fit, repeated over random splits
  reps <- lapply(seq_len(N_SPLIT[[m]]), function(r) {
    set.seed(4140 + r)
    analyze(score_crossfit(models[[m]], sample(rep(seq_len(K), length.out = n))))
  })
  bq <- do.call(rbind, lapply(reps, `[[`, "by_q"))
  agg <- do.call(rbind, lapply(seq_len(Q), function(q) {
    b <- bq[bq$fifth == q, ]
    e <- median_agg(b$est, b$se); l <- median_agg(b$log_rr, b$se_log_rr)
    data.frame(fifth = q, n = median(b$n), control_risk = median(b$control_risk),
               est = e[["est"]], se = e[["se"]], log_rr = l[["est"]], se_log_rr = l[["se"]])
  }))
  fifths[[length(fifths) + 1]] <- cbind(model = m, scoring = "Cross-fit", agg)
  tt <- do.call(rbind, lapply(reps, function(x) x$tests))
  tr <- median_agg(tt[, "trend"], tt[, "trend_se"]); gp <- median_agg(tt[, "gap"], tt[, "gap_se"])
  tests[[length(tests) + 1]] <- data.frame(model = m, scoring = "Cross-fit",
    trend = tr[["est"]], trend_se = tr[["se"]], gap = gp[["est"]], gap_se = gp[["se"]],
    auc_control = median(tt[, "auc_control"]), auc_treated = median(tt[, "auc_treated"]))
}

fifths <- do.call(rbind, fifths)
fifths$ci_lo <- fifths$est - 1.96 * fifths$se
fifths$ci_hi <- fifths$est + 1.96 * fifths$se
fifths$rr <- exp(fifths$log_rr)
fifths$rr_lo <- exp(fifths$log_rr - 1.96 * fifths$se_log_rr)
fifths$rr_hi <- exp(fifths$log_rr + 1.96 * fifths$se_log_rr)
tests <- do.call(rbind, tests)
tests$trend_p <- 2 * pnorm(-abs(tests$trend / tests$trend_se))
tests$gap_p <- 2 * pnorm(-abs(tests$gap / tests$gap_se))

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(fifths, "output/tables/prognosis.csv", row.names = FALSE)
write.csv(tests, "output/tables/prognosis_tests.csv", row.names = FALSE)

# ---- markdown summary --------------------------------------------------------
md <- c("Effect of aspirin on death or dependence by fifth of predicted untreated risk (1 = best prognosis).",
        "Percentage points; risk ratio = aspirin risk / control risk. Cross-fit: median over random 5-fold splits.", "")
for (m in names(models)) for (sc in c("Cross-fit", "Naive")) {
  f <- fifths[fifths$model == m & fifths$scoring == sc, ]
  t <- tests[tests$model == m & tests$scoring == sc, ]
  md <- c(md, sprintf("### %s, %s", m, sc), "",
          "| Fifth | N | Control risk | Effect (pp) | 95% CI | Risk ratio (95% CI) |", "|---|---|---|---|---|---|")
  for (i in seq_len(nrow(f))) md <- c(md, sprintf("| %d | %s | %.1f%% | %.2f (%.2f) | [%.2f, %.2f] | %.2f (%.2f to %.2f) |",
    f$fifth[i], format(round(f$n[i]), big.mark = ","), 100 * f$control_risk[i], 100 * f$est[i], 100 * f$se[i],
    100 * f$ci_lo[i], 100 * f$ci_hi[i], f$rr[i], f$rr_lo[i], f$rr_hi[i]))
  md <- c(md, "", sprintf("Trend: %.2f pp per 10 pp of predicted risk (SE %.2f, p = %.3f). Worst minus best fifth: %.2f pp (p = %.4f). AUC controls %.3f, treated %.3f.",
                          100 * t$trend, 100 * t$trend_se, t$trend_p, 100 * t$gap, t$gap_p, t$auc_control, t$auc_treated), "")
}
writeLines(md, "output/tables/prognosis.md")
writeLines(md)
