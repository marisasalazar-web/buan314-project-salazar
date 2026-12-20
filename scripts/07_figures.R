# Figures for the report. Each figure is numbered to match its sub-question in
# documentation/eda_plan.md and saved in output/figures as PNG and PDF.
# Draws from the processed data only and changes nothing in it.
# Axis labels come from documentation/codebook.md.

source(file.path("scripts", "figure_style.R"))

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
n_rows <- nrow(d)

# ---- Labels from the codebook -----------------------------------------------
book  <- grep("^\\| `", readLines(file.path("documentation", "codebook.md"), encoding = "UTF-8"), value = TRUE)
cells <- lapply(strsplit(book, " \\| "), trimws)
label <- setNames(sapply(cells, `[`, 2), gsub("[|` ]", "", sapply(cells, `[`, 1)))

source_caption <- paste0(
  "Source: Diabetes 130-US Hospitals for Years 1999-2008, UCI Machine Learning Repository (Clore et al., 2014). ",
  "First stay of each patient; ", format(n_rows, big.mark = ","), " rows.")

# ---- q05: share not discharged home, by diagnosis group ---------------------
q05 <- aggregate(not_home ~ diagnosis_group, data = d, FUN = function(x) c(n = length(x), yes = sum(x)))
q05 <- data.frame(diagnosis_group = q05$diagnosis_group, patients = q05$not_home[, "n"],
                  not_home = q05$not_home[, "yes"])
q05$share <- 100 * q05$not_home / q05$patients
q05 <- q05[order(-q05$share), ]
overall <- 100 * mean(d$not_home)
stopifnot(sum(q05$patients) == n_rows)

cat("Table behind figure q05 (", n_rows, " rows):\n", sep = "")
print(data.frame(`Diagnosis group` = q05$diagnosis_group, Patients = q05$patients,
                 `Not discharged home` = q05$not_home, `Share (%)` = round(q05$share, 1),
                 check.names = FALSE), row.names = FALSE)
cat(sprintf("All patients: %d patients, %d not discharged home, %.1f%%\n\n", n_rows, sum(d$not_home), overall))

q05$diagnosis_group <- factor(as.character(q05$diagnosis_group), levels = rev(as.character(q05$diagnosis_group)))
fig_q05 <- ggplot(q05, aes(x = share, y = diagnosis_group, fill = diagnosis_group)) +
  geom_col(width = 0.72, colour = bar_outline, linewidth = 0.2, show.legend = FALSE) +
  geom_vline(xintercept = overall, linetype = "dashed", colour = ink, linewidth = 0.5) +
  annotate("text", x = overall + 0.8, y = 0.45, label = sprintf("All patients: %.1f%%", overall),
           hjust = 0, vjust = 0, size = 3.3, colour = ink) +
  # Value labels sit on small white boxes so the reference line does not cross the numbers.
  geom_label(aes(x = share + 0.6, y = diagnosis_group, label = sprintf("%.1f%%", share)), inherit.aes = FALSE, hjust = 0, size = 3.3, colour = ink,
             fill = "white", border.colour = "white", label.padding = unit(0.08, "lines")) +
  scale_fill_diagnosis() +
  scale_x_continuous(limits = c(0, 65), breaks = seq(0, 60, 10), labels = function(x) paste0(x, "%"),
                     expand = expansion(mult = c(0, 0.02))) +
  scale_y_discrete(expand = expansion(add = c(0.9, 0.6))) +
  labs(title = paste(strwrap("Injury (56.2%) and Musculoskeletal conditions (56.0%) had the highest non-home discharge rates. These rates were substantially higher than Digestive conditions (21.5%).", 68), collapse = "\n"),
       x = paste0(label[["not_home"]], " (% of patients)"),
       y = label[["diagnosis_group"]],
       caption = paste(strwrap(source_caption, 105), collapse = "\n")) +
  theme(panel.grid.major.y = element_blank(), plot.title = element_text(size = rel(1.05)))
save_figure(fig_q05, "q05_not_home_by_diagnosis", height = 4.6)
