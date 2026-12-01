# Step 2: regression adjustment (CRA and IRA) across nested control sets.
# Run from the repository root:
#   Rscript code/02_regression_adjustment.R
# Requires: sandwich
library(sandwich)

df <- read.csv("data/processed/ist_clean2.csv", stringsAsFactors = FALSE)

# ---- control sets (same definitions as code/01_clean_data.R) ----------------
# The one-hot groups contain every level, so one reference level per group is
# dropped to avoid perfect collinearity with the intercept. We drop the most
# common level so each dummy reads as "vs. the typical patient".
drop_ref <- function(cols) {
  cols[-which.max(colSums(df[cols]))]
}
grp <- function(prefix) {
  cols <- grep(paste0("^", prefix, "_"), names(df), value = TRUE)
  drop_ref(setdiff(cols, paste0(prefix, "_grp")))  # skip pooled subgroup columns
}

S1 <- c("AGE", "male", "RSBP", "RATRIAL", grp("RCONSC"), grp("STYPE"))
S2 <- c(S1, "RDELAY", "RSLEEP", "RASP3", grp("CT_status"))
S3 <- c(S2, grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), grp("REGION"))
sets <- list("Set 1" = S1, "Set 2" = S2, "Set 3" = S3)

# ---- estimators --------------------------------------------------------------
# All SEs are heteroskedasticity-robust (HC2; for the difference in means it
# equals the Neyman variance estimator for a randomized experiment).
robust_se <- function(fit, term) sqrt(vcovHC(fit, type = "HC2")[term, term])

est_dim <- function(y) {
  fit <- lm(df[[y]] ~ D, data = df)
  c(est = coef(fit)[["D"]], se = robust_se(fit, "D"), k = 0, p_int = NA)
}

# CRA: Y ~ D + X  (assumes a common treatment effect for everyone)
est_cra <- function(y, X) {
  f <- reformulate(c("D", X), response = y)
  fit <- lm(f, data = df)
  c(est = coef(fit)[["D"]], se = robust_se(fit, "D"), k = length(X), p_int = NA)
}

# IRA (as in Lab 2): Y ~ D + Xc + D:Xc, with Xc = X demeaned at the full-sample
# mean. Demeaning makes the coefficient on D the average treatment effect.
# Also returns a robust Wald test that all D:Xc interactions are zero, i.e. that
# the treatment effect does not vary with the covariates.
est_ira <- function(y, X) {
  Xc <- scale(as.matrix(df[X]), center = TRUE, scale = FALSE)
  colnames(Xc) <- paste0(X, "_c")
  dat <- data.frame(y = df[[y]], D = df$D, Xc)
  int <- paste0("D:", colnames(Xc))
  fit <- lm(reformulate(c("D", colnames(Xc), int), response = "y"), data = dat)
  V <- vcovHC(fit, type = "HC2")
  b <- coef(fit)[int]
  W <- as.numeric(t(b) %*% solve(V[int, int], b))
  c(est = coef(fit)[["D"]], se = sqrt(V["D", "D"]), k = length(X),
    p_int = pchisq(W, df = length(int), lower.tail = FALSE))
}

# ---- run ---------------------------------------------------------------------
outcomes <- c("Death or dependence" = "Y_dead_dep", "Death only" = "Y_dead")
rows <- list()
for (oname in names(outcomes)) {
  y <- outcomes[[oname]]
  rows[[length(rows) + 1]] <- c(outcome = oname, spec = "Diff. in means", est_dim(y))
  for (s in names(sets)) {
    rows[[length(rows) + 1]] <- c(outcome = oname, spec = paste("CRA,", s), est_cra(y, sets[[s]]))
    rows[[length(rows) + 1]] <- c(outcome = oname, spec = paste("IRA,", s), est_ira(y, sets[[s]]))
  }
}
res <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
for (v in c("est", "se", "k", "p_int")) res[[v]] <- as.numeric(res[[v]])
res$ci_lo <- res$est - 1.96 * res$se
res$ci_hi <- res$est + 1.96 * res$se
dim_se <- ave(res$se, res$outcome, FUN = function(s) s[1])
res$se_vs_dim <- res$se / dim_se  # < 1 means more precise than diff. in means

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(res, "output/tables/regression_adjustment.csv", row.names = FALSE)

# ---- pretty print (percentage points) ---------------------------------------
pp <- function(x) sprintf("%.2f", 100 * x)
md <- c("| Outcome | Specification | # controls | Effect (pp) | Robust SE | 95% CI | SE / SE(DIM) | Interactions p |",
        "|---|---|---|---|---|---|---|---|")
for (i in seq_len(nrow(res))) {
  r <- res[i, ]
  md <- c(md, sprintf("| %s | %s | %d | %s | %s | [%s, %s] | %.3f | %s |",
    r$outcome, r$spec, as.integer(r$k), pp(r$est), pp(r$se), pp(r$ci_lo), pp(r$ci_hi),
    r$se_vs_dim, ifelse(is.na(r$p_int), "", sprintf("%.3f", r$p_int))))
}
writeLines(md, "output/tables/regression_adjustment.md")
writeLines(md)
