##################################################################################

# This script estimates how predicted weather-driven asylum applications and
# temperature in the origin country relate to news coverage of the origin in
# articles on migration and in other articles, and generates Extended Data
# Figure 3.

# Data called by this script are in data/edfig3.csv. Functions shared with
# Extended Data Figure 2 are in code/media_data.R.

##################################################################################

##################################################################################
# Set up
##################################################################################

source("code/media_data.R")

bx <- prep_bx(fread("data/edfig3.csv", na.strings = ""))
bx[, `:=`(gap_cov = y_mig - y_non, gap_ch = ch_mig - ch_non)]
outs <- c("y_mig", "y_non", "gap_cov", "ch_mig", "ch_non", "gap_ch")
ra <- rbindlist(lapply(outs, est, rhs = "lW", v = "lW"))
rb <- rbindlist(lapply(outs, est, rhs = "temp + prec", v = "temp"))
for (r in list(ra, rb)) print(r[, .(y, var, e = round(e, 2), ci = sprintf("[%.1f, %.1f]", l, h), p = signif(p, 3), n)])

grp <- c("Migration articles", "Non-migration articles")
rows <- c("All coverage of the origin", "Coverage of the origin with\na climate theme")
cols <- c("Migration articles" = "#0072B2", "Non-migration articles" = "#D55E00")   # Okabe-Ito blue / vermillion
shp <- c("Migration articles" = 16, "Non-migration articles" = 17)
mk <- function(r) {   # row 2 = all coverage, row 1 = climate theme; migration above, non-migration below
  pts <- r[y %in% c("y_mig", "y_non", "ch_mig", "ch_non")]
  pts[, `:=`(row = fifelse(y %like% "^y_", 2, 1), term = factor(fifelse(y %like% "_mig$", grp[1], grp[2]), levels = grp))]
  pts[, yy := row + fifelse(term == grp[1], 0.17, -0.17)]
  brk <- r[y %in% c("gap_cov", "gap_ch"), .(row = fifelse(y == "gap_cov", 2, 1), p_diff = p)]
  list(pts = pts, brk = brk)
}
A <- mk(ra); B <- mk(rb)

build_channels <- function(hy, neg) {
  th <- th_base() + theme(axis.text.y = element_text(size = 7, colour = "black", lineheight = 1.05, hjust = 1),
                          axis.title.y = element_blank())
  num <- scales::label_number(style_negative = if (neg == "-") "hyphen" else "minus", drop0trailing = TRUE)
  fnum <- function(v) { s <- formatC(abs(v), format = "f", digits = 1); ifelse(v < 0, paste0(neg, s), s) }
  fp <- function(p) formatC(p, format = "f", digits = ifelse(p < 0.1, 3, 2))
  panel <- function(D, xlim, brks, xt) {
    pts <- copy(D$pts); brk <- copy(D$brk)
    xb <- max(pts$h) + 0.06 * diff(xlim)   # bracket at the same x in both rows, right of all intervals
    tick <- 0.025 * diff(xlim)
    brk[, `:=`(x = xb, y1 = row + 0.17, y0 = row - 0.17, lab = sprintf('italic(p)~"="~"%s"', sapply(p_diff, fp)))]
    pts[, lab := fnum(e)]
    ggplot(pts) +
      geom_vline(xintercept = 0, linetype = "dashed", linewidth = 0.25, colour = "grey45") +
      geom_linerange(aes(y = yy, xmin = l, xmax = h, colour = term), linewidth = 0.5) +
      geom_point(aes(e, yy, colour = term, shape = term), size = 1.6) +
      # estimate label on a white box so it stays legible where it crosses the zero line
      geom_label(aes(e, yy, label = lab, colour = term), vjust = -0.45, size = 6.5 / .pt, family = "Helvetica",
                 fill = "white", linewidth = 0, label.padding = unit(0.25, "mm"), show.legend = FALSE) +
      # square bracket joining the two estimates of a row, with the p-value of their difference
      geom_segment(data = brk, aes(x = x, xend = x, y = y0, yend = y1), linewidth = 0.3) +
      geom_segment(data = brk, aes(x = x - tick, xend = x, y = y1, yend = y1), linewidth = 0.3) +
      geom_segment(data = brk, aes(x = x - tick, xend = x, y = y0, yend = y0), linewidth = 0.3) +
      geom_text(data = brk, aes(x + 0.6 * tick, row, label = lab), parse = TRUE, hjust = 0,
                size = 6.5 / .pt, family = "Helvetica") +
      scale_colour_manual(values = cols, name = NULL) +
      scale_shape_manual(values = shp, name = NULL) +
      scale_y_continuous(breaks = 2:1, labels = rows, limits = c(0.5, 2.6), expand = expansion(0)) +
      scale_x_continuous(labels = num, breaks = brks, expand = expansion(mult = c(0.03, 0))) +
      coord_cartesian(xlim = xlim, clip = "off") +
      labs(x = xt) + th
  }
  pa <- panel(A, c(-1, 10.5), seq(0, 8, 2),
              paste0("Effect of predicted weather", hy, "driven applications<br>on coverage (%)"))
  pb <- panel(B, c(-6.5, 6.5), seq(-6, 4, 2),
              paste0("Effect of current", hy, "year temperature<br>at the origin on coverage (%)"))
  # legend taken from panel a and placed as a full-width row, so it is centred on the whole figure
  lg <- ggplotGrob(pa + theme(legend.position = "bottom", legend.direction = "horizontal",
                              legend.margin = margin(0, 0, 0, 0), legend.background = element_blank(),
                              legend.text = element_text(size = 8, margin = margin(r = 6)),
                              legend.key.size = unit(4, "mm")))
  lg <- gtable::gtable_filter(lg, "guide-box-bottom")
  nl <- theme(legend.position = "none")
  top <- (pa + labs(tag = "a") + tag_theme + nl) + (pb + labs(tag = "b") + tag_theme + nl) + plot_layout(widths = c(1, 1))
  wrap_elements(full = top) / wrap_elements(full = lg) + plot_layout(heights = c(1, 0.075)) &
    theme(plot.margin = margin(0, 0, 0, 0))
}
save_fig(build_channels, "edfig3_media_channels", 180, 80)
