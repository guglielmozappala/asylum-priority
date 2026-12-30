##################################################################################

# This script estimates the relationship between predicted weather-driven asylum
# applications and climate themes in European news on refugees and migration,
# and generates Extended Data Figure 2.

# Data called by this script are in data/edfig2.csv. Functions shared with
# Extended Data Figure 3 are in code/media_data.R.

##################################################################################

##################################################################################
# Set up
##################################################################################

source("code/media_data.R")

ed <- fread("data/edfig2.csv", na.strings = "")
dy <- ed[panel == "a", .(d, year, iv = log(W), y = 100 * n_ref_climhaz / n_ref)]
bx <- prep_bx(ed[panel == "b", .(o, d, year, W, n_mig_climhaz)])

m_a <- feols(y ~ iv | d + year, data = dy, cluster = ~d)
m_b <- feols(ch_mig ~ lW | od + dyear, data = bx, cluster = ~o)
coefs <- function(m, v) c(b = unname(coef(m)[v]), se = unname(se(m)[v]), n = nobs(m))
ea <- coefs(m_a, "iv"); eb <- coefs(m_b, "lW")
cat(sprintf("Extended Data Fig. 2: (a) b = %.4f (SE %.4f), N = %d | (b) b = %.4f (SE %.4f), N = %d\n",
            ea["b"], ea["se"], ea["n"], eb["b"], eb["se"], eb["n"]))

dy[, `:=`(xr = resid(feols(iv ~ 1 | d + year, dy)), yr = resid(feols(y ~ 1 | d + year, dy)))]
fx <- feols(lW ~ 1 | od + dyear, bx); fy <- feols(ch_mig ~ 1 | od + dyear, bx)
stopifnot(identical(obs(fx), obs(fy)), identical(obs(fx), obs(m_b)))
NBINS <- 40   # equal-count bins of the residualised regressor
bs <- data.table(xr = resid(fx), yr = resid(fy))
bs[, bin := cut(xr, quantile(xr, 0:NBINS / NBINS), include.lowest = TRUE, labels = FALSE)]
bins <- bs[, .(xr = mean(xr), yr = mean(yr), n = .N), by = bin]

# fit line through the origin of the residuals with slope b, 95% band b*x +- 1.96*se*|x|
fit_df <- function(e, xs) {
  g <- seq(min(xs), max(xs), length.out = 200)
  data.frame(x = g, fit = e["b"] * g, lo = e["b"] * g - 1.96 * e["se"] * abs(g), hi = e["b"] * g + 1.96 * e["se"] * abs(g))
}
fa <- fit_df(ea, dy$xr); fb <- fit_df(eb, bins$xr)
# plotmath label: beta = 4.82 (s.e. 1.41), N = 140
blab <- function(e) sprintf('beta == %s"%.2f"~"(s.e. %.2f),"~italic(N) == "%s"', if (e["b"] < 0) "-" else "",
                            abs(e["b"]), e["se"], format(e["n"], big.mark = ","))

build_climhaz <- function(hy, neg) {
  th <- th_base() + theme(axis.title.y = element_markdown(size = 8, colour = "black", lineheight = 1.15,
                                                          margin = margin(r = 3)))
  wd <- paste0("weather", hy, "driven")
  num <- scales::label_number(style_negative = if (neg == "-") "hyphen" else "minus", drop0trailing = FALSE)
  scat <- function(fit, pts, e, size, alpha, xt, yt, ybrk) {
    ggplot() +
      geom_ribbon(data = fit, aes(x, ymin = lo, ymax = hi), fill = "grey45", alpha = 0.3) +
      geom_hline(yintercept = 0, linetype = "dashed", linewidth = 0.25, colour = "grey45") +
      geom_line(data = fit, aes(x, fit), colour = "black", linewidth = 0.4) +
      geom_point(data = pts, aes(xr, yr), colour = "#0072B2", size = size, alpha = alpha, stroke = if (alpha < 1) 0 else 0.5) +
      annotate("text", x = -Inf, y = Inf, label = blab(e), parse = TRUE, hjust = -0.08, vjust = 1.4,
               size = 7 / .pt, family = "Helvetica") +
      labs(x = xt, y = yt) +
      scale_x_continuous(labels = num) +
      scale_y_continuous(breaks = ybrk, labels = num, expand = expansion(mult = c(0.04, 0.12))) + th
  }
  pa <- scat(fa, dy, ea, 0.9, 0.75,
             paste0("Predicted ", wd, " asylum applications to the<br>destination (residual)"),
             "Articles on refugees in the destination's media<br>with a climate theme (residual)",
             scales::breaks_pretty(n = 6))
  pb <- scat(fb, bins, eb, 1.6, 1,
             paste0("Predicted ", wd, " asylum applications from the<br>origin to the destination (residual)"),
             "Articles on migration in the destination's media<br>mentioning the origin with a climate theme (residual)",
             waiver())
  (pa + labs(tag = "a") + tag_theme) + (pb + labs(tag = "b") + tag_theme)
}
save_fig(build_climhaz, "edfig2_media_climate", 180, 88)
