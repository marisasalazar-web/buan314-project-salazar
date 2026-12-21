# Classification problem: linear probability model. An ordinary linear regression
# of not_home (1 = not discharged home, 0 = discharged home) on the predictors
# Marisa chose before fitting (documentation/model_plan.md). Uses every row of the
# processed data; no split, no transformation, no automatic choice of predictors.
# Predicted probabilities are used as they come: not trimmed, rounded or capped.
# Reads the processed data and changes nothing in it.

source(file.path("scripts", "figure_style.R"))

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
n_processed <- nrow(d)

target     <- "not_home"
predictors <- c("age_band", "diagnosis_group", "admission_type",
                "prior_inpatient_visits", "prior_outpatient_visits", "prior_emergency_visits")
reference  <- c(age_band = "[40-50)", diagnosis_group = "Circulatory", admission_type = "Emergency")
cutoff <- 0.5

# ---- Check the target's coding against the codebook --------------------------
# Codebook: 0 = discharged to home (code 1); 1 = any other destination; home with
# home health (code 6) counts as 1. discharge_code is read here only for this check.
stopifnot(all(d$not_home %in% c(0, 1)),
          all(d$not_home == as.integer(as.character(d$discharge_code) != "1")),
          all(d$not_home[as.character(d$discharge_code) == "6"] == 1))
coding_check <- table(discharge_code_is_1 = as.character(d$discharge_code) == "1", not_home = d$not_home)

# ---- Model data -------------------------------------------------------------
# Each category predictor is compared with its reference category. age_band is
# stored as an ordered category; inside the model it is treated as plain categories
# so each band is compared with [40-50). The data file is not changed.
m <- d[c(target, predictors)]
for (v in names(reference)) {
  m[[v]] <- relevel(factor(as.character(m[[v]]), levels = levels(d[[v]])), ref = reference[[v]])
}
complete <- complete.cases(m)
missing_by_variable <- colSums(is.na(m))
m <- m[complete, ]
n_used <- nrow(m)

fit <- lm(not_home ~ age_band + diagnosis_group + admission_type +
            prior_inpatient_visits + prior_outpatient_visits + prior_emergency_visits, data = m)
stopifnot(nobs(fit) == n_used)
p <- fitted(fit)                      # predicted probabilities, unaltered

# ---- Table of estimates -----------------------------------------------------
s <- summary(fit)$coefficients
term_variable <- function(term) { for (v in predictors) if (startsWith(term, v)) return(v); "(Intercept)" }
vars <- vapply(rownames(s), term_variable, "")
estimates <- data.frame(
  term = rownames(s), variable = vars,
  category = ifelse(vars %in% names(reference), substring(rownames(s), nchar(vars) + 1), ""),
  compared_with = ifelse(vars %in% names(reference), reference[vars], ""),
  estimate = round(s[, "Estimate"], 4), std_error = round(s[, "Std. Error"], 4),
  t_value = round(s[, "t value"], 2), p_value = signif(s[, "Pr(>|t|)"], 3), row.names = NULL)
estimates$compared_with[estimates$term == "(Intercept)"] <- "Prediction for the reference patient: [40-50), Circulatory, Emergency, no prior visits"

# ---- Fitted equation --------------------------------------------------------
b <- coef(fit)
term_text <- function(term) { v <- term_variable(term)
  if (v %in% names(reference)) sprintf("[%s = %s]", v, substring(term, nchar(v) + 1)) else v }
pieces <- vapply(names(b)[-1], function(t) sprintf("%s %.4f x %s", if (b[[t]] < 0) "-" else "+", abs(b[[t]]), term_text(t)), "")
equation <- paste0("Predicted probability of not going home = ", sprintf("%.4f", b[[1]]), "\n    ",
                   paste(pieces, collapse = "\n    "),
                   "\n\nEach [variable = category] is 1 if the patient is in that category and 0 otherwise.",
                   "\nCategories left out are the comparison groups: age_band = [40-50), diagnosis_group = Circulatory, admission_type = Emergency.")

# ---- Fit, range of predictions, classification ------------------------------
pred_yes <- as.integer(p >= cutoff)
actual   <- m$not_home
confusion <- table(Predicted = factor(ifelse(pred_yes == 1, "Not home (1)", "Home (0)"), levels = c("Home (0)", "Not home (1)")),
                   Actual    = factor(ifelse(actual == 1, "Not home (1)", "Home (0)"), levels = c("Home (0)", "Not home (1)")))
correct  <- sum(pred_yes == actual)
majority <- as.integer(mean(actual) >= 0.5)              # the more common category
baseline <- sum(actual == majority)

fit_stats <- data.frame(
  measure = c("Rows in processed data", "Rows used", "Rows left out for missing values",
              "R-squared", "Adjusted R-squared",
              "Smallest predicted probability", "Largest predicted probability",
              "Predictions below 0", "Share below 0 (%)", "Predictions above 1", "Share above 1 (%)",
              "Cutoff for predicting yes (not home)",
              "Classified correctly", "Share classified correctly (%)",
              sprintf("Correct by always guessing the more common category (%s)", if (majority == 1) "not home" else "home"),
              "Share correct by always guessing it (%)",
              "Share of yes rows in the data (%)", "Average predicted probability (%)",
              "Terms estimated (including intercept)"),
  value = c(n_processed, n_used, n_processed - n_used,
            round(summary(fit)$r.squared, 4), round(summary(fit)$adj.r.squared, 4),
            round(min(p), 4), round(max(p), 4),
            sum(p < 0), round(100 * mean(p < 0), 2), sum(p > 1), round(100 * mean(p > 1), 2),
            cutoff, correct, round(100 * correct / n_used, 2), baseline, round(100 * baseline / n_used, 2),
            round(100 * mean(actual), 4), round(100 * mean(p), 4), length(b)))

# ---- Save -------------------------------------------------------------------
write.csv(estimates, file.path("output", "tables", "c01_not_home_estimates.csv"), row.names = FALSE)
write.csv(fit_stats, file.path("output", "tables", "c02_not_home_fit.csv"), row.names = FALSE)
write.csv(as.data.frame.matrix(confusion) |> (\(x) cbind(Predicted = rownames(x), x))(),
          file.path("output", "tables", "c03_not_home_confusion.csv"), row.names = FALSE)
writeLines(equation, file.path("output", "tables", "c04_not_home_equation.txt"))

# ---- Figure: predicted probability for actual yes and actual no rows ---------
plot_data <- data.frame(p = p, outcome = not_home_label(actual))
counts <- table(plot_data$outcome)
plot_data$panel <- factor(paste0("Actually ", tolower(plot_data$outcome), " (n = ", format(counts[as.character(plot_data$outcome)], big.mark = ","), ")"))
plot_data$panel <- factor(plot_data$panel, levels = unique(plot_data$panel[order(plot_data$outcome)]))
source_caption <- "Source: Diabetes 130-US Hospitals for Years 1999-2008, UCI Machine Learning Repository (Clore et al., 2014). First stay of each patient."
fig_c01 <- ggplot(plot_data, aes(x = p, fill = outcome)) +
  geom_histogram(binwidth = 0.02, boundary = 0, colour = "white", linewidth = 0.1) +
  geom_vline(xintercept = cutoff, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_vline(xintercept = c(0, 1), colour = ink_muted, linewidth = 0.3) +
  facet_wrap(~ panel, ncol = 1) +
  scale_fill_not_home(guide = "none") +
  scale_x_continuous(breaks = seq(-0.2, 1, 0.1), labels = function(x) sprintf("%.1f", x)) +
  scale_y_continuous(labels = function(x) format(x, big.mark = ",")) +
  labs(title = "Predicted probability of not going home, by actual discharge",
       x = "Predicted probability of not being discharged home (linear probability model)",
       y = "Patients (bars 0.02 wide)",
       caption = paste(strwrap(paste(source_caption, sprintf("Linear regression on all %s rows; predictions are not trimmed or capped.", format(n_used, big.mark = ",")),
                                     "Dashed line: cutoff 0.5 (at or above = predicted not home). Solid lines at 0 and 1."), 105), collapse = "\n")) +
  theme(panel.grid.minor = element_blank())
save_figure(fig_c01, "c01_not_home_predicted_probability", height = 5.6)

# ---- Report -----------------------------------------------------------------
options(width = 200)
cat("Coding check (discharge code 1 vs not_home):\n"); print(coding_check)
cat("\nRows in processed data:", n_processed, "| rows used:", n_used, "| left out for missing values:", n_processed - n_used, "\n")
cat("Missing values by model variable:\n"); print(missing_by_variable)
cat("\nComparison categories:", paste(names(reference), "=", reference, collapse = "; "), "\n\n")
print(estimates, row.names = FALSE)
cat("\n", equation, "\n\n", sep = "")
print(fit_stats, row.names = FALSE)
cat("\nPredicted against actual (cutoff 0.5):\n"); print(confusion)
cat(sprintf("\nShare of yes rows: %.6f%%   Average predicted probability: %.6f%%   Difference: %.2e\n",
            100 * mean(actual), 100 * mean(p), mean(p) - mean(actual)))
