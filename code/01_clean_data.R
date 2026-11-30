# Step 1b: apply data fixes (base R). Run from the repository root:
#   Rscript code/01_clean_data.R
raw <- read.csv("data/raw/ist_data.csv", stringsAsFactors = FALSE)
df  <- raw

# 1. drop exact duplicate rows (keep first copy)
df <- df[!duplicated(df), ]; rownames(df) <- NULL
cat("rows after dropping duplicates:", nrow(df), "\n")

# 2. infarct visible but no CT -> recode RCT to Y
bad <- df$RVISINF == "Y" & df$RCT == "N"
df$RCT[bad] <- "Y"; cat("RCT recoded for", sum(bad), "row(s)\n")

# core variables
df$Y_dead_dep <- as.integer(df$OCCODE %in% c(1, 2))
df$Y_dead     <- as.integer(df$OCCODE == 1)
df$D          <- as.integer(df$RXASP == "Y")
for (v in c("RSLEEP", "RATRIAL", "RCT", "RVISINF", "RASP3")) df[[v]] <- as.integer(df[[v]] == "Y")
df$male <- as.integer(df$SEX == "M")
df$CT_status <- ifelse(df$RCT == 0, "noCT", ifelse(df$RVISINF == 1, "CT_infarct", "CT_noinfarct"))
for (k in 1:8) {
  v <- paste0("RDEF", k)
  df[[paste0(v, "_Y")]] <- as.integer(df[[v]] == "Y")
  df[[paste0(v, "_C")]] <- as.integer(df[[v]] == "C")
}
onehot <- function(x, prefix) {
  lv <- sort(unique(x)); m <- sapply(lv, function(l) as.integer(x == l))
  colnames(m) <- gsub(" ", "_", paste0(prefix, "_", lv)); as.data.frame(m)
}
dm <- cbind(onehot(df$RCONSC, "RCONSC"), onehot(df$STYPE, "STYPE"),
            onehot(df$REGION, "REGION"), onehot(df$CT_status, "CT_status"))
df <- cbind(df, dm)

# 3. pooled variables for SUBGROUP analysis only (models keep the full dummies)
df$STYPE_grp  <- ifelse(df$STYPE %in% c("OTH", "POCS"), "POCS_OTH", df$STYPE)
df$REGION_grp <- ifelse(df$REGION %in% c("europe", "oceania"), df$REGION, "other")
df$alert      <- as.integer(df$RCONSC == "F")
df$age_grp    <- cut(df$AGE, c(0, 64, 74, 84, 200), labels = c("<65", "65-74", "75-84", "85+"))

# 4. pre-specified control sets (nested)
cn <- names(dm)
S1 <- c("AGE", "male", "RSBP", "RATRIAL", grep("^(RCONSC|STYPE)_", cn, value = TRUE))
S2 <- c(S1, "RDELAY", "RSLEEP", "RASP3", grep("^CT_status_", cn, value = TRUE))
S3 <- c(S2, grep("^RDEF[0-9]_[YC]$", names(df), value = TRUE), grep("^REGION_", cn, value = TRUE))
subgroups <- c("age_grp", "male", "RATRIAL", "STYPE_grp", "alert", "REGION_grp")
cat("set sizes:", length(S1), length(S2), length(S3), "\n")

write.csv(df, "data/processed/ist_clean2.csv", row.names = FALSE)
print(table(df$D))
for (y in c("Y_dead_dep", "Y_dead")) {
  y1 <- df[[y]][df$D == 1]; y0 <- df[[y]][df$D == 0]
  cat(y, "DIM:", round(mean(y1) - mean(y0), 4), " SE:",
      round(sqrt(var(y1)/length(y1) + var(y0)/length(y0)), 4), "\n")
}
