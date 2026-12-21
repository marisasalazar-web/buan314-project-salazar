# Figure style for the whole project.
# Every figure script loads it first with:
#   source(file.path("scripts", "figure_style.R"))
# It defines the fixed color of every category, the age-band scale, the
# correlation scale, the theme (white background, light gridlines, text sizes)
# and the figure size. It also writes the same colors to
# output/figure_style.css, so the HTML report can use identical values.
# It reads no data and changes no data.

library(ggplot2)

# ---- Colors ----------------------------------------------------------------
# Okabe-Ito palette (Okabe & Ito, "Color Universal Design", 2008): eight colors
# chosen to stay distinguishable under the common forms of color-vision deficiency.
okabe_ito <- c(orange = "#E69F00", sky_blue = "#56B4E9", bluish_green = "#009E73",
               yellow = "#F0E442", blue = "#0072B2", vermillion = "#D55E00",
               reddish_purple = "#CC79A7", black = "#000000")
# "Other" and "Not recorded" (categories that are not a real group) are light gray.
# A mid gray such as #999999 has the same lightness as several Okabe-Ito colors and
# is confused with them under color-vision deficiency; this lighter gray is not
# (checked in scripts/06_check_figure_style.R).
neutral_gray <- "#C8C8C8"

# Primary diagnosis group: the eight named groups take the eight Okabe-Ito colors.
colors_diagnosis <- c(
  Circulatory     = okabe_ito[["orange"]],
  Respiratory     = okabe_ito[["sky_blue"]],
  Digestive       = okabe_ito[["bluish_green"]],
  Diabetes        = okabe_ito[["yellow"]],
  Injury          = okabe_ito[["blue"]],
  Musculoskeletal = okabe_ito[["vermillion"]],
  Genitourinary   = okabe_ito[["reddish_purple"]],
  Neoplasms       = okabe_ito[["black"]],
  Other           = neutral_gray)

# Admission type, grouped. These must not reuse a diagnosis color (all eight
# Okabe-Ito colors are taken), or a reader moving between figures could read an
# admission type as a diagnosis group. The three recorded types are ordered by
# urgency, so they take three steps of one purple, darkest for Emergency; purple
# is not used for any diagnosis group. Not recorded stays gray, as for Other.
colors_admission_type <- c(
  Emergency      = "#2A0F55",
  Urgent         = "#5E3D9E",
  Elective       = "#9A80D4",
  "Not recorded" = neutral_gray)
# Admission type also has a fixed shape (filled shapes 21-24), used in every
# figure that shows it, so it never depends on color alone.
shapes_admission_type <- c(Emergency = 21, Urgent = 22, Elective = 24, "Not recorded" = 23)   # circle, square, triangle, diamond

# Yes/no target. The data store 0 and 1; not_home_label() turns them into these names.
colors_not_home <- c(
  "Discharged home"     = okabe_ito[["blue"]],
  "Not discharged home" = okabe_ito[["vermillion"]])
not_home_label <- function(x) factor(ifelse(x == 1, "Not discharged home", "Discharged home"),
                                     levels = names(colors_not_home))

# Age band is ordered: one hue (blue), light for the youngest to dark for the oldest.
# Steps are even in lightness (OKLab), and the lightest step still shows on white.
age_levels <- c("[0-10)", "[10-20)", "[20-30)", "[30-40)", "[40-50)",
                "[50-60)", "[60-70)", "[70-80)", "[80-90)", "[90-100)")
colors_age_band <- setNames(colorRampPalette(c("#9DB9DD", "#051A3A"), space = "Lab")(10), age_levels)

# Correlation heat map: its own diverging scale, blue (negative) - white (0) - red (positive).
colors_correlation <- c(low = "#2166AC", mid = "#FFFFFF", high = "#B2182B")

# Text and frame colors.
ink         <- "#222222"   # titles and labels
ink_muted   <- "#555555"   # axis text, captions
grid_color  <- "#E5E5E5"   # light gridlines
bar_outline <- "#4D4D4D"   # thin outline around filled shapes, so pale colors (yellow, light gray) show on white

# ---- Scales: use these so a category always gets its own color --------------
# Colors are matched by category name, so a category keeps its color even when
# others are filtered out of a figure.
project_scale <- function(aesthetic, values) {
  force(aesthetic); force(values)
  function(...) scale_discrete_manual(aesthetic, values = values, breaks = names(values), ...)
}
scale_fill_diagnosis       <- project_scale("fill",   colors_diagnosis)
scale_colour_diagnosis     <- project_scale("colour", colors_diagnosis)
scale_fill_admission_type  <- project_scale("fill",   colors_admission_type)
scale_colour_admission_type <- project_scale("colour", colors_admission_type)
scale_fill_not_home        <- project_scale("fill",   colors_not_home)
scale_colour_not_home      <- project_scale("colour", colors_not_home)
scale_fill_age_band        <- project_scale("fill",   colors_age_band)
scale_colour_age_band      <- project_scale("colour", colors_age_band)
scale_fill_correlation <- function(...)
  scale_fill_gradient2(low = colors_correlation[["low"]], mid = colors_correlation[["mid"]],
                       high = colors_correlation[["high"]], midpoint = 0, limits = c(-1, 1),
                       breaks = seq(-1, 1, 0.5), name = "Correlation", ...)

# ---- Theme and size ---------------------------------------------------------
# Figures are saved 6.5 inches wide, the text width of a letter-size page with
# 1-inch margins, so the sizes below are the printed sizes: body text 11 pt,
# axis labels 10 pt, title 13 pt.
fig_width  <- 6.5
fig_height <- 4.5
base_size  <- 11

theme_project <- function(base_size = 11) {
  theme_minimal(base_size = base_size) +
    theme(plot.background   = element_rect(fill = "white", colour = NA),
          panel.background  = element_rect(fill = "white", colour = NA),
          panel.grid.major  = element_line(colour = grid_color, linewidth = 0.3),
          panel.grid.minor  = element_blank(),
          text              = element_text(colour = ink),
          axis.text         = element_text(colour = ink_muted, size = rel(0.9)),
          axis.title        = element_text(colour = ink, size = rel(0.95)),
          plot.title        = element_text(size = rel(1.2), face = "bold"),
          plot.title.position = "plot",
          plot.subtitle     = element_text(colour = ink_muted),
          plot.caption      = element_text(colour = ink_muted, size = rel(0.8), hjust = 0),
          plot.caption.position = "plot",
          legend.position   = "top",
          legend.justification = "left",
          legend.text       = element_text(size = rel(0.9)),
          strip.text        = element_text(colour = ink, face = "bold", hjust = 0))
}
theme_set(theme_project(base_size))

# Save a figure as PNG (for viewing) and PDF (for the LaTeX report) in output/figures.
save_figure <- function(plot, name, width = fig_width, height = fig_height) {
  dir <- file.path("output", "figures")
  ggsave(file.path(dir, paste0(name, ".png")), plot, width = width, height = height,
         dpi = 300, device = ragg::agg_png, bg = "white")
  ggsave(file.path(dir, paste0(name, ".pdf")), plot, width = width, height = height, bg = "white")
  cat("Saved", paste0(name, ".png and .pdf in"), dir, "\n")
}

# ---- Same colors for the HTML report ----------------------------------------
# output/figure_style.css holds every color as a CSS variable. The HTML report
# is one self-contained file, so this block is copied into its <style> element.
write_figure_css <- function(path = file.path("output", "figure_style.css")) {
  slug <- function(x) gsub("^-|-$", "", gsub("[^a-z0-9]+", "-", tolower(x)))
  block <- function(prefix, values) sprintf("  --color-%s-%s: %s;", prefix, slug(names(values)), toupper(values))
  lines <- c("/* Generated by scripts/figure_style.R. Do not edit by hand: change the R script and rerun it.",
             "   Copy this block into the <style> element of docs/index.html. */",
             ":root {",
             "  /* Frame and text */",
             "  --fig-background: #FFFFFF;",
             sprintf("  --fig-ink: %s;", ink), sprintf("  --fig-ink-muted: %s;", ink_muted),
             sprintf("  --fig-grid: %s;", grid_color), sprintf("  --fig-outline: %s;", bar_outline),
             "  --fig-font-family: \"Helvetica Neue\", Helvetica, Arial, sans-serif;",
             "  --fig-font-size: 16px;        /* body text on screen */",
             "  --fig-axis-font-size: 14px;   /* axis labels and legend */",
             "  --fig-title-font-size: 19px;",
             "  /* Primary diagnosis group */", block("diagnosis", colors_diagnosis),
             "  /* Admission type */", block("admission", colors_admission_type),
             "  /* Discharge (yes/no target) */", block("discharge", colors_not_home),
             "  /* Age band, light (youngest) to dark (oldest) */", block("age", colors_age_band),
             "  /* Correlation heat map: negative, zero, positive */", block("correlation", colors_correlation),
             "}")
  writeLines(lines, path)
  invisible(path)
}
write_figure_css()
