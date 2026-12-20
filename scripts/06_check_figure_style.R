# Checks the project figure style (scripts/figure_style.R).
# 1. Draws a sample figure with every category in its color.
# 2. Simulates the three common forms of color-vision deficiency and measures
#    how far apart every pair of colors stays; saves the numbers and a picture.
# 3. Checks that each color scale gives every category its own fixed color.
# Reads no data and changes no data. Stops with "STYLE CHECK FAILED" if a check fails.

source(file.path("scripts", "figure_style.R"))

# ---- Color math (no extra package needed) -----------------------------------
# Simulation: Machado, Oliveira & Fernandes (2009), full severity (1.0),
# applied to linear RGB. Distance: Euclidean distance in OKLab x 100
# (Ottosson 2020), a scale on which about 1 unit is the smallest visible step.
machado <- list(
  Protanopia   = matrix(c( 0.152286, 1.052583, -0.204868,  0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998), 3, byrow = TRUE),
  Deuteranopia = matrix(c( 0.367322, 0.860646, -0.227968,  0.280085, 0.672501, 0.047413, -0.011820,  0.042940, 0.968881), 3, byrow = TRUE),
  Tritanopia   = matrix(c( 1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602,  0.004733,  0.691367, 0.303900), 3, byrow = TRUE))
to_linear   <- function(c) ifelse(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055)^2.4)
from_linear <- function(c) { c <- pmin(pmax(c, 0), 1); ifelse(c <= 0.0031308, 12.92 * c, 1.055 * c^(1 / 2.4) - 0.055) }
hex_linear  <- function(hex) to_linear(col2rgb(hex)[, 1] / 255)
oklab <- function(lin) {
  lms <- c(0.4122214708, 0.5363325363, 0.0514459929, 0.2119034982, 0.6806995451, 0.1073969566,
           0.0883024619, 0.2817188376, 0.6299787005)
  l <- (matrix(lms, 3, byrow = TRUE) %*% lin)^(1 / 3)
  drop(matrix(c(0.2104542553, 0.7936177850, -0.0040720468, 1.9779984951, -2.4285922050, 0.4505937099,
                0.0259040371, 0.7827717662, -0.8086757660), 3, byrow = TRUE) %*% l)
}
simulate <- function(hex, vision) {
  lin <- hex_linear(hex)
  if (vision != "Normal vision") lin <- to_linear(from_linear(machado[[vision]] %*% lin))
  lin
}
sim_hex <- function(hex, vision) { s <- from_linear(simulate(hex, vision)); rgb(s[1], s[2], s[3]) }
delta_e <- function(a, b, vision) 100 * sqrt(sum((oklab(simulate(a, vision)) - oklab(simulate(b, vision)))^2))
contrast_white <- function(hex) { y <- sum(c(0.2126, 0.7152, 0.0722) * hex_linear(hex)); 1.05 / (y + 0.05) }
visions <- c("Normal vision", names(machado))

sets <- list("Primary diagnosis group" = colors_diagnosis, "Admission type" = colors_admission_type,
             "Discharge" = colors_not_home)

# ---- 1. Every pair of category colors, under each kind of vision ------------
# Thresholds: 8 or more = clearly distinguishable; 6 to 8 = usable only with
# labels; under 6 = too close. Every pair is tested, not only neighbors,
# because bars may be sorted differently in different figures.
rows <- list()
for (v in names(sets)) {
  cl <- sets[[v]]; pr <- combn(names(cl), 2)
  for (k in seq_len(ncol(pr))) {
    d <- sapply(visions, function(s) delta_e(cl[[pr[1, k]]], cl[[pr[2, k]]], s))
    rows[[length(rows) + 1]] <- data.frame(variable = v, first = pr[1, k], second = pr[2, k], t(round(d, 1)), check.names = FALSE)
  }
}
pairs <- do.call(rbind, rows)
pairs$Worst <- apply(pairs[visions], 1, min)
pairs$Verdict <- ifelse(pairs[["Normal vision"]] < 15, "too close in normal vision",
                 ifelse(pairs$Worst >= 8, "distinguishable",
                 ifelse(pairs$Worst >= 6, "close: needs labels", "too close")))
names(pairs)[1:3] <- c("Variable", "First category", "Second category")
write.csv(pairs, file.path("output", "tables", "style_color_vision_pairs.csv"), row.names = FALSE)

# ---- 2. Each color against the white background, and the age scale ----------
single <- do.call(rbind, lapply(names(sets), function(v)
  data.frame(Variable = v, Category = names(sets[[v]]), Color = unname(sets[[v]]),
             `Contrast with white` = round(sapply(sets[[v]], contrast_white), 2), check.names = FALSE)))
age_L <- sapply(colors_age_band, function(h) oklab(hex_linear(h))[1])
age <- data.frame(Variable = "Age band", Category = age_levels, Color = unname(colors_age_band),
                  `Contrast with white` = round(sapply(colors_age_band, contrast_white), 2),
                  `Lightness step from previous band` = round(c(NA, -diff(age_L)), 3), check.names = FALSE)
single$`Lightness step from previous band` <- NA
write.csv(rbind(single, age), file.path("output", "tables", "style_colors.csv"), row.names = FALSE, na = "")

# ---- 3. The scales give each category its fixed color -----------------------
scale_ok <- function(scale, colors) {
  df <- data.frame(g = factor(rev(names(colors)), levels = rev(names(colors))), y = 1)
  built <- ggplot_build(ggplot(df, aes(g, y, fill = g)) + geom_col() + scale)$data[[1]]
  identical(toupper(built$fill), toupper(unname(colors[rev(names(colors))])))
}
scale_ok_subset <- function(scale, colors) {          # with some categories missing
  keep <- names(colors)[c(TRUE, FALSE)]
  df <- data.frame(g = factor(keep, levels = keep), y = 1)
  built <- ggplot_build(ggplot(df, aes(g, y, fill = g)) + geom_col() + scale)$data[[1]]
  identical(toupper(built$fill), toupper(unname(colors[keep])))
}
tests <- c(
  "Diagnosis scale gives each group its color"           = scale_ok(scale_fill_diagnosis(), colors_diagnosis),
  "Diagnosis colors unchanged when groups are missing"   = scale_ok_subset(scale_fill_diagnosis(), colors_diagnosis),
  "Admission type scale gives each type its color"        = scale_ok(scale_fill_admission_type(), colors_admission_type),
  "Discharge scale gives each outcome its color"          = scale_ok(scale_fill_not_home(), colors_not_home),
  "not_home_label turns 0/1 into the scale's names"       = identical(as.character(not_home_label(c(0, 1))), names(colors_not_home)),
  "Age scale gives each band its color"                   = scale_ok(scale_fill_age_band(), colors_age_band),
  "Diagnosis colors are 8 Okabe-Ito colors plus gray"     = setequal(colors_diagnosis[1:8], okabe_ito) && colors_diagnosis[["Other"]] == neutral_gray,
  "Not recorded is gray"                                  = colors_admission_type[["Not recorded"]] == neutral_gray,
  "No category pair too close in normal vision"           = all(pairs[["Normal vision"]] >= 15),
  "No category pair too close under any simulation"       = all(pairs$Worst >= 6),
  "Age bands get darker at every step (lightness >= 0.06)" = all(-diff(age_L) >= 0.06 - 1e-9),
  "Lightest age band shows on white (contrast >= 2)"      = contrast_white(colors_age_band[[1]]) >= 2,
  "Age bands distinguishable step to step under every simulation (5 or more)" =
    all(sapply(visions, function(s) sapply(2:10, function(i) delta_e(colors_age_band[[i - 1]], colors_age_band[[i]], s))) >= 5))

# ---- 4. Figures -----------------------------------------------------------------
all_sets <- c(sets, list("Age band" = colors_age_band))
sw <- do.call(rbind, lapply(names(all_sets), function(v) {
  cl <- all_sets[[v]]
  data.frame(variable = factor(v, levels = names(all_sets)), category = factor(names(cl), levels = rev(names(cl))),
             hex = unname(cl))
}))
sw$label <- paste0(sw$category, "  ", sw$hex)
sample_fig <- ggplot(sw, aes(x = 1, y = category, fill = hex)) +
  geom_tile(width = 0.9, height = 0.85, colour = bar_outline, linewidth = 0.2) +
  geom_text(aes(x = 1.5, label = label), hjust = 0, size = 3.3, colour = ink) +
  scale_fill_identity() +
  scale_x_continuous(limits = c(0.5, 4.2)) +
  facet_wrap(~ variable, scales = "free_y", ncol = 2) +
  labs(title = "Project colors", subtitle = "Every category in the color it keeps in all figures",
       caption = "Diagnosis groups: Okabe-Ito palette, with gray for Other. Not recorded is gray. Age band: one hue, light to dark.") +
  theme(axis.text = element_blank(), axis.title = element_blank(), panel.grid.major = element_blank())
save_figure(sample_fig, "style_sample", height = 6)

cvd <- do.call(rbind, lapply(visions, function(s) transform(sw, vision = factor(s, levels = visions),
                                                            shown = vapply(hex, sim_hex, "", vision = s))))
cvd_fig <- ggplot(cvd, aes(x = vision, y = category, fill = shown)) +
  geom_tile(width = 0.92, height = 0.85, colour = bar_outline, linewidth = 0.2) +
  scale_fill_identity() +
  facet_wrap(~ variable, scales = "free_y", ncol = 2) +
  labs(title = "Project colors under simulated color-vision deficiency",
       subtitle = "Machado et al. (2009) simulation at full severity",
       x = NULL, y = NULL) +
  theme(panel.grid.major = element_blank(), axis.text.x = element_text(angle = 30, hjust = 1))
save_figure(cvd_fig, "style_color_vision_check", height = 7)

# ---- Report -----------------------------------------------------------------
cat("\nPairs of category colors (OKLab distance x 100; 8+ distinguishable, 6-8 needs labels, under 6 too close):\n")
print(pairs, row.names = FALSE)
cat("\nAge band steps and contrast with white:\n"); print(age, row.names = FALSE)
cat("\n"); for (t in names(tests)) cat(if (tests[[t]]) "PASS" else "FAIL", " ", t, "\n", sep = "")
if (!all(tests)) stop("STYLE CHECK FAILED: ", sum(!tests), " test(s)")
cat(length(tests), "of", length(tests), "style checks passed.\n")
