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

# Axis labels carry each group's number of patients, e.g. "Injury (n = 4,525)".
q05$group_label <- paste0(q05$diagnosis_group, " (n = ", format(q05$patients, big.mark = ",", trim = TRUE), ")")
q05$group_label <- factor(q05$group_label, levels = rev(q05$group_label))
# Value labels sit inside each bar at its left end, so the reference line never
# crosses them. Text is white on dark bars and dark on light bars.
lum <- function(hex) { c <- col2rgb(hex)[, 1] / 255; c <- ifelse(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055)^2.4); sum(c(0.2126, 0.7152, 0.0722) * c) }
q05$text_colour <- ifelse(sapply(colors_diagnosis[as.character(q05$diagnosis_group)], lum) < 0.25, "white", ink)
fig_q05 <- ggplot(q05, aes(x = share, y = group_label, fill = diagnosis_group)) +
  geom_col(width = 0.72, colour = bar_outline, linewidth = 0.2, show.legend = FALSE) +
  geom_vline(xintercept = overall, linetype = "dashed", colour = ink, linewidth = 0.5) +
  annotate("label", x = overall + 0.8, y = 0.45, label = sprintf("All patients: %.1f%%", overall),
           hjust = 0, vjust = 0, size = 3.3, colour = ink, fill = "white", border.colour = "white") +
  geom_text(aes(x = 1, label = sprintf("%.1f%%", share), colour = text_colour), hjust = 0, size = 3.3) +
  scale_colour_identity() +
  scale_fill_diagnosis() +
  scale_x_continuous(limits = c(0, 65), breaks = seq(0, 60, 10), labels = function(x) paste0(x, "%"),
                     expand = expansion(mult = c(0, 0.02))) +
  scale_y_discrete(expand = expansion(add = c(0.9, 0.6))) +
  # The title does not fit on one line at 6.5 inches without shrinking the text, so it wraps.
  labs(title = paste(strwrap("More than half of injury and musculoskeletal patients do not go home after discharge", 62), collapse = "\n"),
       x = "Share not discharged home (% of patients)",
       y = label[["diagnosis_group"]],
       caption = paste(strwrap(source_caption, 105), collapse = "\n")) +
  theme(panel.grid.major.y = element_blank())
save_figure(fig_q05, "q05_not_home_by_diagnosis", height = 4.6)

# ---- Shared helpers for the figures below -----------------------------------
fmt_n   <- function(x) format(x, big.mark = ",", trim = TRUE)
caption_rows <- function(extra = NULL) paste(strwrap(paste(c(source_caption, extra), collapse = " "), 105), collapse = "\n")
wrap_title <- function(x, width = 62) paste(strwrap(x, width), collapse = "\n")
overall_procedures <- mean(d$procedures)
overall_not_home   <- 100 * mean(d$not_home)
axis_procedures <- "Average procedures per stay (other than lab tests)"
axis_not_home   <- "Share not discharged home (% of patients)"

# ---- q04: average procedures per stay, by diagnosis group (ranked dot plot) --
q04 <- aggregate(procedures ~ diagnosis_group, data = d, FUN = function(x) c(n = length(x), mean = mean(x)))
q04 <- data.frame(diagnosis_group = q04$diagnosis_group, patients = q04$procedures[, "n"], mean = q04$procedures[, "mean"])
q04 <- q04[order(-q04$mean), ]
stopifnot(sum(q04$patients) == n_rows)
cat("Table behind figure q04 (", n_rows, " rows):\n", sep = "")
print(data.frame(`Diagnosis group` = q04$diagnosis_group, Patients = q04$patients,
                 `Average procedures` = round(q04$mean, 2), check.names = FALSE), row.names = FALSE)
cat(sprintf("All patients: %d patients, average %.2f procedures\n\n", n_rows, overall_procedures))

q04$group_label <- factor(paste0(q04$diagnosis_group, " (n = ", fmt_n(q04$patients), ")"),
                          levels = rev(paste0(q04$diagnosis_group, " (n = ", fmt_n(q04$patients), ")")))
fig_q04 <- ggplot(q04, aes(x = mean, y = group_label, fill = diagnosis_group)) +
  geom_vline(xintercept = overall_procedures, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_segment(aes(x = 0, xend = mean, yend = group_label), colour = grid_color, linewidth = 0.6) +
  geom_point(shape = 21, size = 4, colour = bar_outline, stroke = 0.4, show.legend = FALSE) +
  # Each value label also gives the difference from the all-patient average, so a
  # dot sitting on the dashed line (Digestive, 1.43) still shows which side it is on.
  # White backing keeps the dashed line from running through a label.
  geom_label(data = q04, aes(x = mean + 0.05, y = group_label, label = sprintf("%.2f (%+.2f)", mean, mean - overall_procedures)),
             inherit.aes = FALSE, hjust = 0, size = 3.2, colour = ink, fill = "white", border.colour = "white",
             label.padding = unit(0.08, "lines")) +
  annotate("label", x = overall_procedures + 0.04, y = 0.45, label = sprintf("All patients: %.2f", overall_procedures),
           hjust = 0, vjust = 0, size = 3.3, colour = ink, fill = "white", border.colour = "white") +
  scale_fill_diagnosis() +
  scale_x_continuous(limits = c(0, 2.85), breaks = seq(0, 2.5, 0.5), expand = expansion(mult = c(0, 0.02))) +
  scale_y_discrete(expand = expansion(add = c(0.9, 0.7))) +
  labs(title = wrap_title("Neoplasm and circulatory patients average about two procedures per stay; respiratory and diabetes patients fewer than one"),
       x = axis_procedures, y = label[["diagnosis_group"]],
       caption = caption_rows("In brackets: difference from the all-patient average.")) +
  theme(panel.grid.major.y = element_blank(), axis.title.y = element_text(margin = margin(r = 10)))
save_figure(fig_q04, "q04_procedures_by_diagnosis", height = 4.6)

# ---- q08: share not discharged home, by age band (line chart with points) ---
q08 <- aggregate(not_home ~ age_band, data = d, FUN = function(x) c(n = length(x), yes = sum(x)))
q08 <- data.frame(age_band = q08$age_band, patients = q08$not_home[, "n"], not_home = q08$not_home[, "yes"])
q08 <- q08[match(age_levels, q08$age_band), ]
q08$share <- 100 * q08$not_home / q08$patients
stopifnot(sum(q08$patients) == n_rows, all(diff(q08$share) > 0))
cat("Table behind figure q08 (", n_rows, " rows):\n", sep = "")
print(data.frame(`Age band` = q08$age_band, Patients = q08$patients, `Not discharged home` = q08$not_home,
                 `Share (%)` = round(q08$share, 1), check.names = FALSE), row.names = FALSE)
cat(sprintf("All patients: %d patients, %.1f%% not discharged home\n\n", n_rows, overall_not_home))

q08$band_label <- factor(paste0(q08$age_band, "\n", fmt_n(q08$patients)), levels = paste0(q08$age_band, "\n", fmt_n(q08$patients)))
fig_q08 <- ggplot(q08, aes(x = band_label, y = share, group = 1)) +
  geom_hline(yintercept = overall_not_home, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_line(colour = colors_age_band[["[70-80)"]], linewidth = 0.8) +
  geom_point(aes(fill = age_band), shape = 21, size = 3.2, colour = bar_outline, stroke = 0.4, show.legend = FALSE) +
  # Value labels sit to the upper left of each point, clear of the rising line.
  geom_text(aes(label = sprintf("%.1f%%", share)), hjust = 1, nudge_x = -0.12, nudge_y = 2.2, size = 3.1, colour = ink) +
  annotate("label", x = 0.45, y = overall_not_home + 1.5, label = sprintf("All patients: %.1f%%", overall_not_home),
           hjust = 0, vjust = 0, size = 3.3, colour = ink, fill = "white", border.colour = "white") +
  scale_fill_age_band() +
  scale_y_continuous(limits = c(0, 80), breaks = seq(0, 80, 20), labels = function(x) paste0(x, "%"),
                     expand = expansion(mult = c(0, 0.02))) +
  scale_x_discrete(expand = expansion(add = c(0.9, 0.4))) +
  labs(title = wrap_title("The share not discharged home rises in every age band, from 3.5% under age 10 to 71.9% at 90 and over"),
       x = "Age (10-year bands)", y = axis_not_home,
       caption = caption_rows(sprintf("Number under each band: its patients. The two youngest bands are small (%s and %s patients).",
                                      fmt_n(q08$patients[1]), fmt_n(q08$patients[2])))) +
  theme(panel.grid.major.x = element_blank(), axis.text.x = element_text(size = rel(0.9), lineheight = 0.95))
save_figure(fig_q08, "q08_not_home_by_age", height = 4.6)

# ---- q10: share not discharged home by age band, one panel per diagnosis group
q10 <- aggregate(not_home ~ diagnosis_group + age_band, data = d, FUN = function(x) c(n = length(x), yes = sum(x)))
q10 <- data.frame(diagnosis_group = q10$diagnosis_group, age_band = factor(q10$age_band, levels = age_levels),
                  patients = q10$not_home[, "n"], not_home = q10$not_home[, "yes"])
q10$share <- 100 * q10$not_home / q10$patients
q10 <- q10[order(q10$diagnosis_group, q10$age_band), ]
stopifnot(sum(q10$patients) == n_rows)
q10$drawn <- q10$patients >= 30
cat("Table behind figure q10 (", n_rows, " rows; cells under 30 patients are not drawn):\n", sep = "")
print(data.frame(`Diagnosis group` = q10$diagnosis_group, `Age band` = q10$age_band, Patients = q10$patients,
                 `Not discharged home` = q10$not_home, `Share (%)` = round(q10$share, 1),
                 Drawn = ifelse(q10$drawn, "yes", "no (under 30)"), check.names = FALSE), row.names = FALSE)
hidden <- q10[!q10$drawn, ]
cat(sprintf("Not drawn: %d cells, %d patients; drawn: %d cells, %d patients\n\n",
            nrow(hidden), sum(hidden$patients), sum(q10$drawn), sum(q10$patients[q10$drawn])))

q10_plot <- q10; q10_plot$share[!q10_plot$drawn] <- NA            # NA breaks the line instead of joining over a gap
q10_plot$diagnosis_group <- factor(q10_plot$diagnosis_group, levels = names(colors_diagnosis))
q10_plot$small <- q10_plot$drawn & q10_plot$patients < 100       # drawn, but 30 to 99 patients: shown as hollow points
n_small <- sum(q10_plot$small)
n_empty <- length(age_levels) * nlevels(q10_plot$diagnosis_group) - nrow(q10)   # age bands with no patients in a group
oldest_drawn <- sapply(split(q10_plot[q10_plot$drawn, ], as.character(q10_plot$diagnosis_group[q10_plot$drawn])),
                       function(x) as.character(max(x$age_band)))
not_90 <- oldest_drawn[oldest_drawn != "[90-100)"]
band_years <- function(b) { x <- as.integer(regmatches(b, gregexpr("[0-9]+", b))[[1]]); sprintf("%d-%d", x[1], x[2] - 1) }   # "[80-90)" -> "80-89"
stopifnot(length(not_90) == 1, names(not_90) == "Musculoskeletal")
short_band <- setNames(c("0", "10", "20", "30", "40", "50", "60", "70", "80", "90"), age_levels)   # lower age of each band
fig_q10 <- ggplot(q10_plot, aes(x = age_band, y = share, group = diagnosis_group, colour = diagnosis_group)) +
  geom_hline(yintercept = overall_not_home, linetype = "dashed", colour = ink, linewidth = 0.4) +
  # A thin dark line under each colored line keeps pale lines (Diabetes yellow, Other gray) visible on white.
  geom_line(colour = bar_outline, linewidth = 1.25, na.rm = TRUE) +
  geom_line(linewidth = 0.75, na.rm = TRUE) +
  geom_point(data = q10_plot[!q10_plot$small, ], aes(fill = diagnosis_group), shape = 21, size = 1.8, colour = bar_outline, stroke = 0.3, na.rm = TRUE) +
  geom_point(data = q10_plot[q10_plot$small, ], shape = 21, size = 1.8, fill = "white", colour = bar_outline, stroke = 0.6) +
  facet_wrap(~ diagnosis_group, ncol = 3) +
  scale_colour_diagnosis(guide = "none") + scale_fill_diagnosis(guide = "none") +
  scale_x_discrete(labels = short_band, drop = FALSE) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 25), labels = function(x) paste0(x, "%")) +
  labs(title = wrap_title("From age 40-50 upward, the share not discharged home climbs in every diagnosis group, reaching 58% to 84% in the oldest group"),
       x = "Age band (lower age of each 10-year band; 90 = 90 and over)", y = axis_not_home,
       caption = caption_rows(c(sprintf("Dashed line: all patients, %.1f%%. Age bands with fewer than 30 patients in a diagnosis group are not drawn (%d of %d cells with patients, %s patients); %d more have no patients. %s patients are shown.",
                                        overall_not_home, nrow(hidden), nrow(q10), fmt_n(sum(hidden$patients)), n_empty, fmt_n(sum(q10$patients[q10$drawn]))),
                                sprintf("Hollow points: 30 to 99 patients (%d points). The oldest group is 90 and over, except Musculoskeletal (%s; its 90 and over band has %d patients).",
                                        n_small, band_years(not_90[[1]]),
                                        q10$patients[q10$diagnosis_group == "Musculoskeletal" & q10$age_band == "[90-100)"])))) +
  theme(panel.grid.major.x = element_blank(), axis.text = element_text(size = rel(0.8)),
        panel.spacing = unit(0.8, "lines"))
save_figure(fig_q10, "q10_not_home_by_diagnosis_and_age", height = 6.4)

# ---- q11: average procedures by diagnosis group and admission type (dot plot)
q11 <- aggregate(procedures ~ diagnosis_group + admission_type, data = d, FUN = function(x) c(n = length(x), mean = mean(x)))
q11 <- data.frame(diagnosis_group = q11$diagnosis_group, admission_type = factor(q11$admission_type, levels = names(colors_admission_type)),
                  patients = q11$procedures[, "n"], mean = q11$procedures[, "mean"])
row_order <- as.character(q04$diagnosis_group)                  # diagnosis groups by overall average, highest first
q11 <- q11[order(match(q11$diagnosis_group, row_order), q11$admission_type), ]
stopifnot(sum(q11$patients) == n_rows, nrow(q11) == 36)
cat("Table behind figure q11 (", n_rows, " rows):\n", sep = "")
print(data.frame(`Diagnosis group` = q11$diagnosis_group, `Admission type` = q11$admission_type, Patients = q11$patients,
                 `Average procedures` = round(q11$mean, 2), check.names = FALSE), row.names = FALSE)
cat("Fewer than 30 patients:", sum(q11$patients < 30), "cells\n\n")

# Within each diagnosis row the four admission types always sit in the same order,
# top to bottom, so dots with nearly equal averages do not hide each other. Thin
# lines separate the rows; the caption says that height within a row means nothing else.
offset <- c(Emergency = 0.33, Urgent = 0.11, Elective = -0.11, "Not recorded" = -0.33)
q11$row <- match(as.character(q11$diagnosis_group), rev(row_order))
q11$y <- q11$row + offset[as.character(q11$admission_type)]
fig_q11 <- ggplot(q11, aes(x = mean, y = y)) +
  geom_vline(xintercept = overall_procedures, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_segment(data = aggregate(mean ~ row, data = q11, FUN = range) |> (\(a) data.frame(row = a$row, lo = a$mean[, 1], hi = a$mean[, 2]))(),
               aes(x = lo, xend = hi, y = row, yend = row), colour = grid_color, linewidth = 1.2, inherit.aes = FALSE) +
  geom_hline(yintercept = seq(1.5, length(row_order) - 0.5, 1), colour = grid_color, linewidth = 0.4) +
  geom_point(aes(fill = admission_type, shape = admission_type, size = patients), colour = bar_outline, stroke = 0.4) +
  annotate("label", x = overall_procedures + 0.04, y = 0.4, label = sprintf("All patients: %.2f", overall_procedures),
           hjust = 0, vjust = 0, size = 3.3, colour = ink, fill = "white", border.colour = "white") +
  scale_fill_admission_type(name = label[["admission_type"]]) +
  scale_shape_manual(values = shapes_admission_type, breaks = names(shapes_admission_type), name = label[["admission_type"]]) +
  # Larger dot = more patients. The smallest group (240) keeps a dot big enough to show its color and shape.
  scale_size(range = c(1.8, 6), limits = c(0, max(q11$patients)), breaks = c(500, 2000, 5000, 10000), labels = fmt_n, name = "Patients") +
  guides(fill = guide_legend(order = 1, title.position = "top", nrow = 1, override.aes = list(size = 3.2)),
         shape = guide_legend(order = 1, title.position = "top", nrow = 1),
         size = guide_legend(order = 2, title.position = "left", nrow = 1, override.aes = list(shape = 21, fill = "white"))) +
  scale_x_continuous(limits = c(0, 3.5), breaks = seq(0, 3.5, 0.5), expand = expansion(mult = c(0, 0.02))) +
  scale_y_continuous(breaks = seq_along(row_order), labels = rev(row_order), expand = expansion(add = c(0.75, 0.45))) +
  labs(title = wrap_title("Elective admissions have more procedures than emergency admissions in every diagnosis group"),
       x = axis_procedures, y = paste0(label[["diagnosis_group"]], "\n(ordered by overall average)"),
       caption = caption_rows(sprintf("Within each row the admission types always sit in the same order, top to bottom: Emergency, Urgent, Elective, Not recorded; height within a row has no other meaning. Larger dots have more patients (%s to %s).",
                                      fmt_n(min(q11$patients)), fmt_n(max(q11$patients))))) +
  theme(panel.grid.major.y = element_blank(), panel.grid.minor.y = element_blank(),
        legend.box = "vertical", legend.box.just = "left", legend.spacing.y = unit(2, "pt"))
save_figure(fig_q11, "q11_procedures_by_diagnosis_and_type", height = 6.0)

# ---- q12: both outcomes, diagnosis group x admission type (bubble scatter) ---
q12 <- aggregate(cbind(procedures, not_home) ~ diagnosis_group + admission_type, data = d, FUN = mean)
q12$patients <- aggregate(procedures ~ diagnosis_group + admission_type, data = d, FUN = length)$procedures
q12$share <- 100 * q12$not_home
q12$admission_type <- factor(q12$admission_type, levels = names(colors_admission_type))
q12$above_both <- q12$procedures > overall_procedures & q12$share > overall_not_home
q12 <- q12[order(-q12$above_both, -q12$patients), ]
stopifnot(sum(q12$patients) == n_rows, nrow(q12) == 36)
cat("Table behind figure q12 (", n_rows, " rows):\n", sep = "")
print(data.frame(`Diagnosis group` = q12$diagnosis_group, `Admission type` = q12$admission_type, Patients = q12$patients,
                 `Average procedures` = round(q12$procedures, 2), `Share not home (%)` = round(q12$share, 1),
                 `Above both` = ifelse(q12$above_both, "yes", ""), check.names = FALSE), row.names = FALSE)
cat(sprintf("Above both averages: %d of %d points, %d patients\n\n", sum(q12$above_both), nrow(q12), sum(q12$patients[q12$above_both])))

# The 11 points above both averages are numbered (largest first) and named in a key,
# so the reader can tell which groups the title counts.
q12$key <- NA_integer_
q12$key[q12$above_both] <- seq_len(sum(q12$above_both))      # q12 is already sorted: above both first, then by patients
key_rows <- q12[q12$above_both, ]
key_num  <- paste(key_rows$key, collapse = "\n")
key_text <- paste(sprintf("%s, %s (%s)", key_rows$diagnosis_group, key_rows$admission_type, fmt_n(key_rows$patients)), collapse = "\n")
q12$key_x <- q12$procedures + 0.025 + 0.11 * sqrt(q12$patients / max(q12$patients))   # just right of each point's edge
q12 <- q12[order(-q12$patients), ]                         # draw large points first so small ones stay on top
fig_q12 <- ggplot(q12, aes(x = procedures, y = share)) +
  geom_vline(xintercept = overall_procedures, linetype = "dashed", colour = ink, linewidth = 0.5) +
  geom_hline(yintercept = overall_not_home, linetype = "dashed", colour = ink, linewidth = 0.5) +
  annotate("text", x = 2.28, y = 70, label = "Above both averages (patients)", hjust = 0, size = 3.1, colour = ink, fontface = "bold") +
  annotate("text", x = overall_procedures + 0.03, y = 6, label = sprintf("All patients: %.2f", overall_procedures), hjust = 0, size = 3, colour = ink) +
  annotate("text", x = 3.45, y = overall_not_home - 2.2, label = sprintf("All patients: %.1f%%", overall_not_home), hjust = 1, size = 3, colour = ink) +
  geom_point(aes(fill = diagnosis_group, shape = admission_type, size = patients), colour = bar_outline, stroke = 0.4, alpha = 0.85) +
  geom_label(data = q12[q12$above_both, ], aes(x = key_x, y = share, label = key), inherit.aes = FALSE, hjust = 0, size = 2.9,
             colour = ink, fontface = "bold", fill = "white", border.colour = "white", label.padding = unit(0.06, "lines")) +
  annotate("text", x = 2.37, y = 67.6, label = key_num, hjust = 1, vjust = 1, size = 2.6, colour = ink, lineheight = 1, fontface = "bold") +
  annotate("text", x = 2.42, y = 67.6, label = key_text, hjust = 0, vjust = 1, size = 2.6, colour = ink, lineheight = 1) +
  scale_fill_diagnosis(name = label[["diagnosis_group"]]) +
  scale_shape_manual(values = shapes_admission_type, breaks = names(shapes_admission_type), name = label[["admission_type"]]) +
  scale_size_area(max_size = 12, breaks = c(500, 2000, 5000, 10000), labels = fmt_n, name = "Patients") +
  guides(fill  = guide_legend(order = 1, title.position = "top", nrow = 2, override.aes = list(shape = 21, size = 3.5, alpha = 1)),
         shape = guide_legend(order = 2, title.position = "left", nrow = 1, override.aes = list(size = 3.5, fill = "white", alpha = 1)),
         size  = guide_legend(order = 3, title.position = "left", nrow = 1, override.aes = list(shape = 21, fill = "white", alpha = 1))) +
  scale_x_continuous(limits = c(0.4, 3.5), breaks = seq(0.5, 3.5, 0.5)) +
  scale_y_continuous(limits = c(5, 71), breaks = seq(10, 70, 10), labels = function(x) paste0(x, "%")) +
  labs(title = wrap_title("11 of 36 diagnosis and admission-type groups, 18,724 patients, are above average on both procedures and non-home discharge"),
       x = axis_procedures, y = axis_not_home,
       caption = caption_rows("Each point is one diagnosis group and admission type (36 points); dashed lines are the averages for all patients. Numbered points are above both averages and are named in the key.")) +
  theme(legend.position = "bottom", legend.box = "vertical", legend.box.just = "left",
        legend.title = element_text(size = rel(0.85)), legend.text = element_text(size = rel(0.8)),
        legend.key.spacing.y = unit(0, "pt"), legend.spacing.y = unit(2, "pt"), legend.margin = margin(0, 0, 0, 0))
save_figure(fig_q12, "q12_both_outcomes_diagnosis_and_type", height = 6.8)
