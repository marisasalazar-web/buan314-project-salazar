# Predictions from both fitted models for three cases the decision-maker would ask
# about. Refits the two planned regressions exactly as in scripts/09 and scripts/10
# (same predictors, reference categories and rows) and checks the coefficients
# against the saved estimate tables. Predictions are reported as they come, not
# adjusted. Reads the processed data and changes nothing in it.

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
predictors <- c("age_band", "diagnosis_group", "admission_type",
                "prior_inpatient_visits", "prior_outpatient_visits", "prior_emergency_visits")
numeric_preds  <- predictors[4:6]
category_preds <- predictors[1:3]

prepare <- function(data, reference) {
  for (v in names(reference))
    data[[v]] <- relevel(factor(as.character(data[[v]]), levels = levels(d[[v]])), ref = reference[[v]])
  data
}
ref_procedures <- c(diagnosis_group = "Other", admission_type = "Emergency", age_band = "[40-50)")
ref_not_home   <- c(age_band = "[40-50)", diagnosis_group = "Circulatory", admission_type = "Emergency")

fit_procedures <- lm(procedures ~ diagnosis_group + admission_type + age_band +
                       prior_inpatient_visits + prior_outpatient_visits + prior_emergency_visits,
                     data = prepare(d, ref_procedures))
fit_not_home <- lm(not_home ~ age_band + diagnosis_group + admission_type +
                     prior_inpatient_visits + prior_outpatient_visits + prior_emergency_visits,
                   data = prepare(d, ref_not_home))

# Same models as the saved ones: every coefficient matches the saved tables.
same_as_saved <- function(fit, file) {
  saved <- read.csv(file.path("output", "tables", file))
  isTRUE(all.equal(unname(round(coef(fit)[saved$term], 4)), saved$estimate))
}
stopifnot(same_as_saved(fit_procedures, "r01_procedures_estimates.csv"),
          same_as_saved(fit_not_home, "c01_not_home_estimates.csv"))

# ---- The three cases ---------------------------------------------------------
cases <- data.frame(
  case = c("Case 1: older injury patient", "Case 2: planned heart procedure", "Case 3: middle-aged respiratory patient with prior admissions"),
  age_band = c("[80-90)", "[60-70)", "[50-60)"),
  diagnosis_group = c("Injury", "Circulatory", "Respiratory"),
  admission_type = c("Emergency", "Elective", "Emergency"),
  prior_inpatient_visits = c(1, 0, 2),
  prior_outpatient_visits = c(0, 0, 0),
  prior_emergency_visits = c(0, 0, 1),
  stringsAsFactors = FALSE)

# ---- Range check: is every value seen in the data? ----------------------------
outside <- sapply(seq_len(nrow(cases)), function(i) {
  bad <- c(
    vapply(category_preds, function(v) if (cases[[v]][i] %in% as.character(d[[v]])) "" else
      sprintf("%s = %s not in data", v, cases[[v]][i]), ""),
    vapply(numeric_preds, function(v) {
      r <- range(d[[v]]); x <- cases[[v]][i]
      if (x >= r[1] && x <= r[2]) "" else sprintf("%s = %s outside %s to %s", v, x, r[1], r[2])
    }, ""))
  bad <- bad[bad != ""]
  if (length(bad)) paste(bad, collapse = "; ") else "none"
})

# ---- How many patients share each case's age band, diagnosis and admission type
match_three <- sapply(seq_len(nrow(cases)), function(i)
  sum(as.character(d$age_band) == cases$age_band[i] & as.character(d$diagnosis_group) == cases$diagnosis_group[i] &
        as.character(d$admission_type) == cases$admission_type[i]))
match_all <- sapply(seq_len(nrow(cases)), function(i)
  sum(as.character(d$age_band) == cases$age_band[i] & as.character(d$diagnosis_group) == cases$diagnosis_group[i] &
        as.character(d$admission_type) == cases$admission_type[i] &
        d$prior_inpatient_visits == cases$prior_inpatient_visits[i] & d$prior_outpatient_visits == cases$prior_outpatient_visits[i] &
        d$prior_emergency_visits == cases$prior_emergency_visits[i]))

# ---- Predictions --------------------------------------------------------------
pred_procedures <- predict(fit_procedures, newdata = prepare(cases, ref_procedures))
pred_not_home   <- predict(fit_not_home,   newdata = prepare(cases, ref_not_home))

result <- data.frame(
  case = cases$case,
  age_band = cases$age_band, diagnosis_group = cases$diagnosis_group, admission_type = cases$admission_type,
  prior_inpatient_visits = cases$prior_inpatient_visits, prior_outpatient_visits = cases$prior_outpatient_visits,
  prior_emergency_visits = cases$prior_emergency_visits,
  predicted_procedures = round(pred_procedures, 4),
  predicted_probability_not_home = round(pred_not_home, 4),
  values_outside_data_range = outside,
  patients_same_age_diagnosis_admission = match_three,
  patients_same_on_all_six_predictors = match_all)
write.csv(result, file.path("output", "tables", "p01_case_predictions.csv"), row.names = FALSE)

# ---- Report, with the arithmetic for case 1 ---------------------------------------
options(width = 200)
print(result, row.names = FALSE)
cat("\nRanges in the data:", paste(numeric_preds, sapply(numeric_preds, function(v) paste(range(d[[v]]), collapse = " to ")), collapse = "; "), "\n")
show_arithmetic <- function(fit, reference, i, label) {
  x <- model.matrix(delete.response(terms(fit)), prepare(cases, reference), xlev = fit$xlevels)[i, ]
  b <- coef(fit); used <- x != 0
  cat(sprintf("\n%s, %s\n", label, cases$case[i]))
  for (t in names(x)[used]) cat(sprintf("  %-32s %9.4f x %-2s = %9.4f\n", t, b[[t]], format(x[[t]]), b[[t]] * x[[t]]))
  cat(sprintf("  Total = %.4f\n", sum(b[used] * x[used])))
}
show_arithmetic(fit_procedures, ref_procedures, 1, "Procedures model")
show_arithmetic(fit_not_home, ref_not_home, 1, "Not-home model")
