# Step 3: covariate balance between aspirin and control arms.
# Run from the repository root:
#   Rscript code/03_balance.R
# Writes output/tables/balance.csv (all covariate columns) and prints the
# headline rows used on the identification slide.

df <- read.csv("data/processed/ist_clean2.csv", stringsAsFactors = FALSE)

# All covariate columns in the largest control set (every one-hot level kept,
# since balance is checked level by level). Same definition as Set 3.
onehot <- function(prefix) {
  setdiff(grep(paste0("^", prefix, "_"), names(df), value = TRUE), paste0(prefix, "_grp"))
}
covs <- c("AGE", "male", "RSBP", "RATRIAL", onehot("RCONSC"), onehot("STYPE"),
          "RDELAY", "RSLEEP", "RASP3", onehot("CT_status"),
          grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), onehot("REGION"))

# Standardized mean difference: (mean_treated - mean_control) / pooled SD
smd <- function(x, d) {
  (mean(x[d == 1]) - mean(x[d == 0])) / sqrt((var(x[d == 1]) + var(x[d == 0])) / 2)
}
bal <- data.frame(
  covariate = covs,
  mean_aspirin = sapply(covs, function(v) mean(df[[v]][df$D == 1])),
  mean_control = sapply(covs, function(v) mean(df[[v]][df$D == 0])),
  smd = sapply(covs, function(v) smd(df[[v]], df$D)),
  row.names = NULL
)

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(bal, "output/tables/balance.csv", row.names = FALSE)

cat("covariate columns:", nrow(bal), "\n")
cat("max |SMD|:", round(max(abs(bal$smd)), 3), "(", bal$covariate[which.max(abs(bal$smd))], ")\n")
cat("columns with |SMD| > 0.1:", sum(abs(bal$smd) > 0.1), "\n\n")

headline <- c(AGE = "Age (years)", male = "Male", RSBP = "Systolic BP (mmHg)",
              RDELAY = "Hours from onset", RATRIAL = "Atrial fibrillation",
              RCONSC_F = "Fully alert", CT_status_noCT = "No CT before randomization",
              RASP3 = "Aspirin in prior 3 days")
h <- bal[match(names(headline), bal$covariate), ]
h$label <- headline
print(h[c("label", "mean_aspirin", "mean_control", "smd")], row.names = FALSE, digits = 3)

# Joint balance test: can the covariates predict assignment at all? Likelihood-
# ratio test of a logit of D on all Set 3 regressors (one baseline level dropped
# per categorical variable) against an intercept-only logit.
drop_ref <- function(cols) cols[-which.max(colSums(df[cols]))]
grp <- function(prefix) drop_ref(onehot(prefix))
S3 <- c("AGE", "male", "RSBP", "RATRIAL", grp("RCONSC"), grp("STYPE"),
        "RDELAY", "RSLEEP", "RASP3", grp("CT_status"),
        grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), grp("REGION"))
full <- glm(reformulate(S3, response = "D"), data = df, family = binomial())
null <- glm(D ~ 1, data = df, family = binomial())
lr <- as.numeric(2 * (logLik(full) - logLik(null)))
p_joint <- pchisq(lr, df = length(S3), lower.tail = FALSE)
cat(sprintf("\njoint balance test (logit LR, %d regressors): chi2 = %.1f, p = %.3f\n",
            length(S3), lr, p_joint))
writeLines(sprintf("joint_balance_lr,%.3f\njoint_balance_df,%d\njoint_balance_p,%.4f",
                   lr, length(S3), p_joint), "output/tables/balance_joint.csv")
