##################################################################################

# This script holds the packages, data transformations, regression and figure
# functions shared by code/edfig2_media_climate.R and
# code/edfig3_media_channels.R, which call it.

# Migration articles are articles with a migration theme; other articles are all
# articles minus migration articles; a climate theme is a climate change or
# weather hazard theme (definitions in code/gdelt/gkg_defs.py).

##################################################################################

##################################################################################
# Set up
##################################################################################

suppressPackageStartupMessages({
  library(fixest)
  library(data.table)
  library(ggplot2)
  library(patchwork)
  library(ggtext)
})

setFixest_notes(FALSE)   # each bilateral regression drops the same 273 singleton cells (7,172 -> 6,899)

# origin-destination-year panel: log predicted weather-driven applications over the year and the five
# preceding years (W), pair and destination-year identifiers, and asinh article counts that mention the origin
prep_bx <- function(bx) {
  bx[, `:=`(lW = log(W), od = paste(o, d), dyear = paste(d, year))]
  if ("n_all" %in% names(bx)) {
    stopifnot(all(bx$n_mig <= bx$n_all), all(bx$n_mig_climhaz <= bx$n_all_climhaz))
    bx[, `:=`(y_mig = asinh(n_mig), y_non = asinh(n_all - n_mig),
              ch_non = asinh(n_all_climhaz - n_mig_climhaz))]
  }
  bx[, ch_mig := asinh(n_mig_climhaz)]
  bx[]
}

# one coefficient of a pair + destination-year FE regression, SE clustered by origin, with its effect per one
# within-FE s.d. of the regressor (x 100: asinh outcomes -> approximately percent)
est <- function(y, rhs, v) {
  dat <- bx[!is.na(get(y)) & !is.na(temp) & !is.na(prec)]
  m <- feols(as.formula(paste(y, "~", rhs, "| od + dyear")), dat, cluster = ~o)
  s <- sd(resid(feols(as.formula(paste(v, "~ 1 | od + dyear")), dat[obs(m)])))
  b <- coef(m)[[v]]; se <- se(m)[[v]]
  data.table(y = y, var = v, b = b, se = se, p = pvalue(m)[[v]], n = nobs(m), sd_x = s,
             e = 100 * b * s, l = 100 * (b - 1.96 * se) * s, h = 100 * (b + 1.96 * se) * s)
}

##################################################################################
# Figure helpers
##################################################################################

th_base <- function() theme_classic(base_size = 7, base_family = "Helvetica") +
  theme(axis.text = element_text(size = 7, colour = "black"),
        axis.title.x = element_markdown(size = 8, colour = "black", lineheight = 1.15, margin = margin(t = 3)),
        axis.line = element_line(linewidth = 0.25, colour = "black"),
        axis.ticks = element_line(linewidth = 0.25, colour = "black"),
        axis.ticks.length = unit(1.2, "mm"),
        panel.grid = element_blank(),
        plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(2, 4, 2, 2, "mm"))
tag_theme <- theme(plot.tag = element_text(size = 8, face = "bold", family = "Helvetica"), plot.tag.position = c(0, 1))

# writes results/figures/<stub>.pdf with the base pdf() device; fonts embedded with ghostscript
save_fig <- function(build, stub, w_mm, h_mm) {
  f <- file.path("results", "figures", paste0(stub, ".pdf"))
  ggsave(f, build("\u00ad", "-"), width = w_mm / 25.4, height = h_mm / 25.4,
         device = grDevices::pdf, encoding = "WinAnsi.enc", useDingbats = FALSE)
  embedFonts(f, options = "-dPDFSETTINGS=/prepress -dEmbedAllFonts=true -dSubsetFonts=true -dCompatibilityLevel=1.5")
  cat("wrote", f, "\n")
}
signed <- function(neg) scales::label_number(style_negative = if (neg == "-") "hyphen" else "minus")

