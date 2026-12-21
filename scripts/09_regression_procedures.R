# Regression problem: ordinary linear regression of procedures on the predictors
# Marisa chose before fitting (documentation/model_plan.md). Uses every row of the
# processed data; no split, no transformation, no automatic choice of predictors.
# Reads the processed data and changes nothing in it.

source(file.path("scripts", "figure_style.R"))
set.seed(314)                                   # only used to pick the three rows worked by hand

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
n_processed <- nrow(d)

target     <- "procedures"
predictors <- c("diagnosis_group", "admission_type", "age_band",
                "prior_inpatient_visits", "prior_outpatient_visits", "prior_emergency_visits")
reference  <- c(diagnosis_group = "Other", admission_type = "Emergency", age_band = "[40-50)")

# ---- Model data -------------------------------------------------------------
# Each category predictor is compared with its reference category (treatment coding).
# age_band is stored as an ordered category; here it is treated as plain categories,
# so each band gets its own comparison with [40-50) instead of polynomial terms.
# This happens only inside the model; the data file is not changed.
m <- d[c(target, predictors)]
for (v in names(reference)) {
  m[[v]] <- relevel(factor(as.character(m[[v]]), levels = levels(d[[v]])), ref = reference[[v]])
}
complete <- complete.cases(m)
missing_by_variable <- colSums(is.na(m))
m <- m[complete, ]
n_used <- nrow(m)

fit <- lm(procedures ~ diagnosis_group + admission_type + age_band +
            prior_inpatient_visits + prior_outpatient_visits + prior_emergency_visits, data = m)
stopifnot(nobs(fit) == n_used)

# ---- Table of estimates -----------------------------------------------------
s <- summary(fit)$coefficients
term_variable <- function(term) {
  for (v in predictors) if (startsWith(term, v)) return(v)
  "(Intercept)"
}
vars <- vapply(rownames(s), term_variable, "")
estimates <- data.frame(
  term       = rownames(s),
  variable   = vars,
  category   = ifelse(vars %in% names(reference), substring(rownames(s), nchar(vars) + 1), ""),
  compared_with = ifelse(vars %in% names(reference), reference[vars], ""),
  estimate   = round(s[, "Estimate"], 4),
  std_error  = round(s[, "Std. Error"], 4),
  t_value    = round(s[, "t value"], 2),
  p_value    = signif(s[, "Pr(>|t|)"], 3),
  row.names = NULL)
estimates$compared_with[estimates$term == "(Intercept)"] <- "Prediction for the reference patient: Other, Emergency, [40-50), no prior visits"

# ---- Fit statistics ---------------------------------------------------------
resid <- residuals(fit); pred <- fitted(fit)
r2   <- summary(fit)$r.squared
adj  <- summary(fit)$adj.r.squared
rmse <- sqrt(mean(resid^2))
fit_stats <- data.frame(
  measure = c("Rows in processed data", "Rows used", "Rows left out for missing values",
              "R-squared", "Adjusted R-squared", "Root mean squared error (procedures)",
              "Terms estimated (including intercept)"),
  value = c(n_processed, n_used, n_processed - n_used, round(r2, 4), round(adj, 4), round(rmse, 4),
            length(coef(fit))))

# ---- Fitted equation --------------------------------------------------------
b <- coef(fit)
term_text <- function(term) {
  v <- term_variable(term)
  if (v %in% names(reference)) sprintf("[%s = %s]", v, substring(term, nchar(v) + 1)) else v
}
pieces <- vapply(names(b)[-1], function(t) sprintf("%s %.4f x %s", if (b[[t]] < 0) "-" else "+", abs(b[[t]]), term_text(t)), "")
equation <- paste0("Predicted procedures = ", sprintf("%.4f", b[[1]]), "\n    ",
                   paste(pieces, collapse = "\n    "),
                   "\n\nEach [variable = category] is 1 if the patient is in that category and 0 otherwise.",
                   "\nCategories left out are the comparison groups: diagnosis_group = Other, admission_type = Emergency, age_band = [40-50).")

# ---- Save -------------------------------------------------------------------
write.csv(estimates, file.path("output", "tables", "r01_procedures_estimates.csv"), row.names = FALSE)
write.csv(fit_stats, file.path("output", "tables", "r02_procedures_fit.csv"), row.names = FALSE)
writeLines(equation, file.path("output", "tables", "r03_procedures_equation.txt"))

# ---- Figures ----------------------------------------------------------------
plot_data <- data.frame(predicted = pred, actual = m$procedures, error = resid)
source_caption <- "Source: Diabetes 130-US Hospitals for Years 1999-2008, UCI Machine Learning Repository (Clore et al., 2014). First stay of each patient."
cap <- function(extra) paste(strwrap(paste(source_caption, sprintf("Linear regression on all %s rows.", format(n_used, big.mark = ",")), extra), 105), collapse = "\n")
point_color <- okabe_ito[["blue"]]

fig_r01 <- ggplot(plot_data, aes(x = predicted, y = actual)) +
  geom_point(colour = point_color, alpha = 0.04, size = 0.8, stroke = 0) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = ink, linewidth = 0.5) +
  coord_equal(xlim = c(-1.5, 6.5), ylim = c(-1.5, 6.5)) +
  scale_x_continuous(breaks = -1:6) + scale_y_continuous(breaks = 0:6) +
  labs(title = "Predicted against actual procedures per stay",
       x = "Predicted procedures (from the regression)", y = "Actual procedures (other than lab tests)",
       caption = cap("Each point is one patient; points are partly transparent, so darker areas hold more patients. Dashed line: predicted = actual.")) +
  theme(panel.grid.minor = element_blank())
save_figure(fig_r01, "r01_procedures_predicted_vs_actual", height = 6.2)

fig_r02 <- ggplot(plot_data, aes(x = predicted, y = error)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_point(colour = point_color, alpha = 0.04, size = 0.8, stroke = 0) +
  scale_x_continuous(breaks = seq(-1, 4, 0.5)) + scale_y_continuous(breaks = -4:6) +
  labs(title = "Prediction errors against predicted procedures per stay",
       x = "Predicted procedures (from the regression)", y = "Prediction error (actual minus predicted, procedures)",
       caption = cap("Each point is one patient; points are partly transparent, so darker areas hold more patients. Dashed line: no error.")) +
  theme(panel.grid.minor = element_blank())
save_figure(fig_r02, "r02_procedures_errors_vs_predicted", height = 4.8)

# ---- Report -----------------------------------------------------------------
options(width = 200)
cat("Rows in processed data:", n_processed, "\nRows used:", n_used, "\nRows left out for missing values:", n_processed - n_used, "\n")
cat("Missing values by model variable:\n"); print(missing_by_variable)
cat("\nComparison categories:", paste(names(reference), "=", reference, collapse = "; "), "\n\n")
print(estimates, row.names = FALSE)
cat("\n"); print(fit_stats, row.names = FALSE)
cat("\n", equation, "\n\n", sep = "")
cat("Prediction range:", round(range(pred), 3), "\n")
cat("Predictions below 0:", sum(pred < 0), "of", n_used, "rows\n")

# Three rows worked by hand (chosen at random with the seed above).
picked <- sort(sample(n_used, 3))
for (i in picked) {
  row <- m[i, ]
  x <- model.matrix(fit)[i, ]
  used <- x != 0
  cat(sprintf("\nRow %d of the processed data\n", which(complete)[i]))
  cat("  Predictors:", paste(predictors, "=", vapply(predictors, function(v) as.character(row[[v]]), ""), collapse = "; "), "\n")
  for (t in names(x)[used]) cat(sprintf("    %-45s %9.4f x %-3s = %9.4f\n", t, b[[t]], format(x[[t]]), b[[t]] * x[[t]]))
  cat(sprintf("  Predicted = %.4f (lm gives %.4f); actual = %d; error = %.4f\n",
              sum(b[used] * x[used]), pred[i], row$procedures, row$procedures - pred[i]))
}
