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
