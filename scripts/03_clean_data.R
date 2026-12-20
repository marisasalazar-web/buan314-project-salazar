# 03_clean_data.R
# Carries out the approved cleaning plan (documentation/cleaning_plan.md).
#
# Reads   data/raw/diabetic_data.csv and data/raw/IDS_mapping.csv (never changed)
# Writes  data/processed/diabetes_first_stays.csv   the cleaned data
#         data/processed/diabetes_first_stays.rds   the same data, keeping R's types
#         documentation/wrangling_log.md            the block between the markers
#
# Steps run in the plan's order and carry the plan's numbers. If any step affects
# a different number of rows or values than the plan predicted, the script stops
# before saving anything.
#
# Uses base R only. Run from the project folder:
#   source("scripts/03_clean_data.R")

raw_file <- file.path("data", "raw", "diabetic_data.csv")
map_file <- file.path("data", "raw", "IDS_mapping.csv")
out_csv  <- file.path("data", "processed", "diabetes_first_stays.csv")
out_rds  <- file.path("data", "processed", "diabetes_first_stays.rds")
log_file <- file.path("documentation", "wrangling_log.md")

# ---- Helpers ----------------------------------------------------------------
num <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

# Stop unless a count equals the number in the approved plan.
expect <- function(step, what, actual, planned) {
  if (!identical(as.integer(actual), as.integer(planned))) {
    stop("Step ", step, ": ", what, " is ", num(actual), " but the plan predicted ",
         num(planned), ". Nothing was saved.", call. = FALSE)
  }
}

steps <- list()
log_step <- function(step, what, why, before, after) {
  steps[[length(steps) + 1]] <<- data.frame(step = step, what = what, why = why,
                                            before = before, after = after)
  cat(sprintf("Step %2d | rows before %7s | after %7s | removed %6s | %s\n",
              step, num(before), num(after), num(before - after), what))
}

d <- read.csv(raw_file, colClasses = "character", check.names = FALSE,
              na.strings = character(0))
raw_rows <- nrow(d)
cat("Raw file:", num(raw_rows), "rows\n")

dead_codes    <- c("11", "19", "20", "21")
unknown_dest  <- c("18", "25", "26")

# Facts about each patient across ALL their encounters, needed for steps 2, 9, 10.
o <- d[order(d$patient_nbr, as.numeric(d$encounter_id)), ]
bands <- c("[0-10)", "[10-20)", "[20-30)", "[30-40)", "[40-50)", "[50-60)",
           "[60-70)", "[70-80)", "[80-90)", "[90-100)")
same  <- o$patient_nbr[-1] == o$patient_nbr[-nrow(o)]
younger    <- same & diff(match(o$age, bands)) < 0
after_dead <- same & o$discharge_disposition_id[-nrow(o)] %in% dead_codes
odd_order  <- unique(o$patient_nbr[-1][younger | after_dead])

# ---- Steps 1 to 4: choose the rows ------------------------------------------
# 1. One row per patient: the lowest encounter_id.
before <- nrow(d)
lowest <- ave(as.numeric(d$encounter_id), d$patient_nbr, FUN = min)
d <- d[as.numeric(d$encounter_id) == lowest, ]
stopifnot(!anyDuplicated(d$patient_nbr))
expect(1, "rows dropped", before - nrow(d), 30248)
log_step(1, "Kept each patient's lowest `encounter_id`",
         "The problem statement is about first stays; each patient counts once. That lower numbers are earlier is UNDOCUMENTED.", before, nrow(d))

# 2. Patients whose encounter order looks wrong: keep (counted after step 4).
log_step(2, "No change: kept patients whose encounter numbers may not follow time (25 remain after step 4)",
         "The file has no dates to show which record is wrong. Limitation to report.", nrow(d), nrow(d))

# 3. Deaths.
before <- nrow(d)
d <- d[!d$discharge_disposition_id %in% dead_codes, ]
expect(3, "rows dropped", before - nrow(d), 1084)
log_step(3, "Dropped first stays that ended in death (codes 11, 19, 20, 21)",
         "Discharge destination does not apply. Done after step 1 so nobody returns through an encounter numbered after their death.", before, nrow(d))

# 4. Unknown discharge destination.
before <- nrow(d)
d <- d[!d$discharge_disposition_id %in% unknown_dest, ]
expect(4, "rows dropped", before - nrow(d), 3252)
expect(2, "rows with a doubtful encounter order", sum(d$patient_nbr %in% odd_order), 25)
log_step(4, "Dropped stays with an unknown discharge destination (codes 18, 25, 26)",
         "The yes/no target cannot be worked out.", before, nrow(d))

# The plan counted steps 5 to 21 on these rows. Steps 10 and 11 then drop 13 of
# them, so later steps are checked against the plan on this copy, and the log
# reports what happened on the rows that were left.
base <- d
expect(4, "rows left", nrow(base), 67182)

# ---- Steps 5 to 7: targets --------------------------------------------------
# 5. Yes/no target.
d$not_home <- as.integer(d$discharge_disposition_id != "1")
expect(5, "stays not discharged home", sum(d$not_home), 22865)
log_step(5, paste0("Created `not_home`: 0 if the discharge code is 1, otherwise 1 (", num(sum(d$not_home)), " not home, ", num(sum(d$not_home == 0)), " home)"),
         "Project rule. Home with home health (code 6) counts as not home.", nrow(d), nrow(d))

# 6. Neonate discharge code for older patients: keep, counted as not home.
neo <- d$discharge_disposition_id == "10" & d$age != "[0-10)"
expect(6, "rows with code 10 aged 10 or over", sum(neo), 6)
stopifnot(all(d$not_home[neo] == 1))
log_step(6, "No change: 6 patients aged 10 or over with the newborn discharge code 10 stay, counted as not home",
         "The code means a move to another hospital.", nrow(d), nrow(d))

# 7. Procedures pile up at 6: keep.
expect(7, "rows with 6 procedures", sum(d$num_procedures == "6"), 3600)
log_step(7, "No change: kept `num_procedures` as recorded (3,600 rows at the maximum, 6)",
         "Whether the count was capped is UNDOCUMENTED. Limitation to report.", nrow(d), nrow(d))

# ---- Steps 8 to 11: missing values ------------------------------------------
# 8. "?" becomes missing in the two needed columns that contain it.
needed <- c("encounter_id", "patient_nbr", "race", "gender", "age", "admission_type_id",
            "discharge_disposition_id", "admission_source_id", "num_procedures",
            "number_outpatient", "number_emergency", "number_inpatient", "diag_1")
q <- colSums(d[needed] == "?")
stopifnot(setequal(names(q)[q > 0], c("race", "diag_1")))
expect(8, "`?` values", sum(q), 1899)
for (col in c("race", "diag_1")) d[[col]][d[[col]] == "?"] <- NA
log_step(8, "Changed `?` to missing: 1,889 values in `race` and 10 in `diag_1`",
         "`?` is the file's own missing marker.", nrow(d), nrow(d))

# 9. Race: stays missing.
expect(9, "missing race values", sum(is.na(d$race)), 1889)
log_step(9, "No change: 1,889 rows with missing race stay, marked missing; race is the value on the first stay",
         "Race is for description only, so it costs the models nothing. To be shown as \"Not recorded\" in tables.", nrow(d), nrow(d))

# 10. Unknown gender.
before <- nrow(d)
d <- d[d$gender != "Unknown/Invalid", ]
expect(10, "rows dropped", before - nrow(d), 3)
log_step(10, "Dropped rows with gender `Unknown/Invalid`; gender is the value on the first stay",
         "Gender is a predictor, and `lm` would silently skip a missing one.", before, nrow(d))

# 11. Missing primary diagnosis.
before <- nrow(d)
d <- d[!is.na(d$diag_1), ]
expect(11, "rows dropped", before - nrow(d), 10)
log_step(11, "Dropped rows with no primary diagnosis",
         "The diagnosis group is a predictor, and any other value would be a guess.", before, nrow(d))

# ---- Steps 12 to 18: predictors ---------------------------------------------
# 12. Diagnosis groups from Table 2 of Strack et al. (2014), using the number
#     before the decimal point. Codes starting with E or V go to Other.
group_dx <- function(x) {
  n <- suppressWarnings(floor(as.numeric(x)))
  g <- rep("Other", length(x))
  g[n %in% c(390:459, 785)] <- "Circulatory"
  g[n %in% c(460:519, 786)] <- "Respiratory"
  g[n %in% c(520:579, 787)] <- "Digestive"
  g[n %in% 250]             <- "Diabetes"
  g[n %in% 800:999]         <- "Injury"
  g[n %in% 710:739]         <- "Musculoskeletal"
  g[n %in% c(580:629, 788)] <- "Genitourinary"
  g[n %in% 140:239]         <- "Neoplasms"
  factor(g, levels = c("Circulatory", "Respiratory", "Digestive", "Diabetes", "Injury",
                       "Musculoskeletal", "Genitourinary", "Neoplasms", "Other"))
}
planned <- c(20228, 9157, 6273, 5504, 4527, 3863, 3361, 2542, 11717)
counted <- table(group_dx(base$diag_1[base$diag_1 != "?"]))
for (i in seq_along(planned)) expect(12, paste("group", names(counted)[i]), counted[[i]], planned[i])
d$diagnosis_group <- group_dx(d$diag_1)
t <- table(d$diagnosis_group)
log_step(12, paste0("Created `diagnosis_group` from `diag_1`: ", paste(names(t), num(as.vector(t)), collapse = ", ")),
         "Nine groups from Table 2 of the introductory paper. The original code is kept.", nrow(d), nrow(d))

# 13 and 14. Admission type.
map <- read.csv(map_file, colClasses = "character", na.strings = character(0))
stopifnot(identical(map$description[match(c("1", "2", "3", "4", "7"), map[[1]])],
                    c("Emergency", "Urgent", "Elective", "Newborn", "Trauma Center")))
type_unknown <- c("5", "6", "8")
group_type <- function(x) {
  g <- c("1" = "Emergency", "2" = "Urgent", "3" = "Elective",
         "5" = "Not recorded", "6" = "Not recorded", "8" = "Not recorded",   # step 13
         "4" = "Not recorded", "7" = "Emergency")[x]                         # step 14
  factor(unname(g), levels = c("Emergency", "Urgent", "Elective", "Not recorded"))
}
expect(13, "unknown admission types", sum(base$admission_type_id %in% type_unknown), 7174)
expect(14, "newborn and trauma rows", sum(base$admission_type_id %in% c("4", "7")), 27)
d$admission_type <- group_type(d$admission_type_id)
log_step(13, paste0("Created `admission_type`; codes 5, 6 and 8 became \"Not recorded\" (", num(sum(d$admission_type_id %in% type_unknown)), " values)"),
         "Keeps these patients in the models and shows that the type is unknown.", nrow(d), nrow(d))
log_step(14, paste0("In `admission_type`, Newborn became \"Not recorded\" (", sum(d$admission_type_id == "4"), ") and Trauma Center joined Emergency (", sum(d$admission_type_id == "7"), ")"),
         "Too few rows to compare. Eight of the 9 newborn codes counted in the plan are for patients aged 10 or over.", nrow(d), nrow(d))

# 15 and 16. Admission source.
source_unknown <- c("9", "15", "17", "20", "21")
group_source <- function(x) {
  g <- rep("Not recorded or other", length(x))                                # steps 15, 16
  g[x == "7"] <- "Emergency room"
  g[x %in% c("1", "2", "3")] <- "Referral"
  g[x %in% c("4", "5", "6", "10", "18", "22", "25", "26")] <- "Transfer"
  factor(g, levels = c("Emergency room", "Referral", "Transfer", "Not recorded or other"))
}
expect(15, "unknown admission sources", sum(base$admission_source_id %in% source_unknown), 4867)
planned <- c(36050, 21837, 4413, 4882)
counted <- table(group_source(base$admission_source_id))
for (i in seq_along(planned)) expect(16, paste("group", names(counted)[i]), counted[[i]], planned[i])
d$admission_source <- group_source(d$admission_source_id)
t <- table(d$admission_source)
log_step(15, paste0("Created `admission_source`; codes 9, 17 and 20 became \"Not recorded or other\" (", num(sum(d$admission_source_id %in% source_unknown)), " values)"),
         "Same reason as step 13.", nrow(d), nrow(d))
log_step(16, paste0("Grouped `admission_source`: ", paste(names(t), num(as.vector(t)), collapse = ", ")),
         "Many codes were too small to compare. Birth codes (11 to 14) and court or police (8) are in the last group.", nrow(d), nrow(d))

# 17. High visit counts: keep.
visits <- c("number_outpatient", "number_emergency", "number_inpatient")
expect(17, "counts above 10", sum(sapply(base[visits], function(x) sum(as.integer(x) > 10))), 110)
log_step(17, "No change: kept high prior-year visit counts as recorded",
         "High counts are possible, and nothing shows they are errors.", nrow(d), nrow(d))

# 18. Age: ordered bands plus a midpoint in years.
stopifnot(all(d$age %in% bands))
d$age_midpoint <- 10L * match(d$age, bands) - 5L
d$age <- factor(d$age, levels = bands, ordered = TRUE)
log_step(18, "Made the age band an ordered category and created `age_midpoint` (5, 15, ... 95 years)",
         "Bands serve the description; the midpoint can serve the models. Exact ages are not in the file.", nrow(d), nrow(d))

# ---- Steps 19 to 21: columns, names and types -------------------------------
# 19. Leave out the columns the analysis does not use.
created <- c("not_home", "diagnosis_group", "admission_type", "admission_source", "age_midpoint")
expect(19, "raw columns left out", length(setdiff(names(d), c(needed, created))), 37)
d <- d[c(needed, created)]
log_step(19, "Left out 37 of the 50 raw columns",
         "Not used by the analysis, mostly empty (`weight`, `medical_specialty`, `payer_code`), or known only after admission.", nrow(d), nrow(d))

# 20. Rename.
new_names <- c(patient_nbr = "patient_id", age = "age_band",
  admission_type_id = "admission_type_code", discharge_disposition_id = "discharge_code",
  admission_source_id = "admission_source_code", num_procedures = "procedures",
  number_outpatient = "prior_outpatient_visits", number_emergency = "prior_emergency_visits",
  number_inpatient = "prior_inpatient_visits", diag_1 = "primary_diagnosis_code")
expect(20, "columns renamed", length(new_names), 10)
hit <- match(names(new_names), names(d)); stopifnot(!anyNA(hit))
names(d)[hit] <- new_names
log_step(20, "Renamed 10 columns (old and new names are in the codebook)", "Clearer names.", nrow(d), nrow(d))

# 21. Types and plain-word labels. Identifiers and codes stay as text.
expect(21, "race labels respaced", sum(base$race == "AfricanAmerican"), 11994)
respaced <- sum(d$race == "AfricanAmerican", na.rm = TRUE)
d$race[which(d$race == "AfricanAmerican")] <- "African American"
d$race   <- factor(d$race, levels = c("African American", "Asian", "Caucasian", "Hispanic", "Other"))
d$gender <- factor(d$gender, levels = c("Female", "Male"))
for (col in c("procedures", "prior_outpatient_visits", "prior_emergency_visits", "prior_inpatient_visits"))
  d[[col]] <- as.integer(d[[col]])
d <- d[c("encounter_id", "patient_id", "procedures", "not_home", "age_band", "age_midpoint",
         "gender", "race", "admission_type", "admission_source", "diagnosis_group",
         "prior_outpatient_visits", "prior_emergency_visits", "prior_inpatient_visits",
         "admission_type_code", "admission_source_code", "discharge_code", "primary_diagnosis_code")]
stopifnot(!anyNA(d[names(d) != "race"]))
log_step(21, paste0("Set column types; wrote `AfricanAmerican` as \"African American\" (", num(respaced), " values)"),
         "Prevents averaging of codes, and tables read properly.", nrow(d), nrow(d))

# ---- Accounting and saving --------------------------------------------------
steps <- do.call(rbind, steps)
stopifnot(steps$before[1] == raw_rows, all(steps$before[-1] == steps$after[-nrow(steps)]),
          raw_rows - sum(steps$before - steps$after) == nrow(d))
expect(11, "rows in the processed file", nrow(d), 67169)

rownames(d) <- NULL
write.csv(d, out_csv, row.names = FALSE, na = "")
saveRDS(d, out_rds)

begin <- "<!-- BEGIN CLEANING STEPS (written by scripts/03_clean_data.R; do not edit by hand) -->"
end   <- "<!-- END CLEANING STEPS -->"
cut <- steps[steps$before != steps$after, ]
block <- c(begin,
  "| Step | What changed | Why | Rows before | Rows after | Script |", "|---|---|---|---:|---:|---|",
  sprintf("| %d | %s | %s | %s | %s | scripts/03_clean_data.R |", steps$step, steps$what, steps$why, num(steps$before), num(steps$after)),
  "", paste0("**Row accounting:** ", num(raw_rows), " raw rows", paste0(" - ", num(cut$before - cut$after), " (step ", cut$step, ")", collapse = ""),
             " = ", num(nrow(d)), " processed rows."), end)
old <- if (file.exists(log_file)) readLines(log_file, encoding = "UTF-8") else character(0)
b <- which(old == begin); e <- which(old == end)
new <- if (length(b) == 1 && length(e) == 1) c(old[seq_len(b - 1)], block, old[-seq_len(e)]) else
  c("# Wrangling log", "", "Step numbers match [cleaning_plan.md](cleaning_plan.md). The plan counted steps 5 to 21 before steps 10 and 11 dropped 13 rows, so a few counts here are slightly lower.", "", block)
con <- file(log_file, open = "wb", encoding = "UTF-8"); writeLines(new, con); close(con)

cat("\nAccounting:", num(raw_rows), "-", num(raw_rows - nrow(d)), "=", num(nrow(d)), "rows;", ncol(d), "columns\nSaved", out_csv, "and", out_rds, "\n")
