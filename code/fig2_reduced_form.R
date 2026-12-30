##################################################################################

# This script estimates the reduced-form effect of exposure to weather shocks in
# asylum origin countries on the political priority of climate change, and
# generates panels a and b of Figure 2.

# Data called by this script are data/fig2a.csv, data/fig2b.csv and
# data/eurobarometer.dta, which is built by code/eurobarometer.do. The
# Eurobarometer files are distributed by GESIS and cannot be redistributed;
# data/README.md lists the files to download.

##################################################################################

##################################################################################
# Set up
##################################################################################

suppressPackageStartupMessages({
  library(haven)
  library(data.table)
  library(fixest)
  library(ggplot2)
})

INST  <- "log_05_pmigr_ctrl_prc"
WCTRL <- c("tot_05_temp1_pop", "tot_05_temp2_pop", "tot_05_prec1_pop", "tot_05_prec2_pop",
           "temp1_pop", "temp2_pop", "prec1_pop", "prec2_pop")
INDIV <- c("sex", "factor(cat_education)", "unemployed", "left_polorientation")
FE    <- "year + cty_d + age + fe_reg_trend + cty_d[age]"
OUTCOMES <- c("CC_euelection", "CC_eu_polpriority")
setFixest_notes(FALSE)

##################################################################################
# 1. respondent-level Eurobarometer variables (built from the GESIS files by code/eurobarometer.do)
##################################################################################
s <- as.data.table(zap_labels(read_dta("data/eurobarometer.dta", col_select = all_of(c(
  OUTCOMES, "sex", "cat_education", "unemployed", "left_polorientation",
  "year", "country_d", "age", "nationality_samecountry")))))
s <- s[nationality_samecountry == 1]

##################################################################################
# 2. destination-year regressors
##################################################################################
# (a) gravity instrument
da <- merge(s, fread("data/fig2a.csv", na.strings = ""), by = c("country_d", "year"))
# (b) shift-share exposure, standardised in code/build_datasets.R
db <- merge(s, fread("data/fig2b.csv", na.strings = ""), by = c("country_d", "year"))
db[, Z_z := shiftshare_z]

##################################################################################
# 3. reduced forms
##################################################################################
rf <- function(y, x, d) {
  m <- feols(as.formula(sprintf("%s ~ %s + %s | %s", y, x, paste(c(WCTRL, INDIV), collapse = " + "), FE)),
             data = d[!is.na(get(x))], cluster = ~cty_d)
  ci <- confint(m, x, level = 0.95)
  data.table(outcome = y, b = unname(coef(m)[x]), se = unname(se(m)[x]),
             lo = ci[1, 1], hi = ci[1, 2], N = nobs(m))
}
res_a <- rbindlist(lapply(OUTCOMES, rf, x = INST, d = da))
res_b <- rbindlist(lapply(OUTCOMES, rf, x = "Z_z", d = db))
cat("\n(a) reduced form on the gravity instrument\n"); print(res_a, digits = 4)
cat("\n(b) reduced form on shift-share exposure (per SD)\n"); print(res_b, digits = 4)

##################################################################################
# 4. figures
##################################################################################
COL_CAMP <- "#FFA500"; COL_PRIO <- "#006400"; A <- 0.75
LAB_CAMP <- "Climate concern\nin European Elections"
LAB_PRIO <- "Climate change\nas political priority"
cols <- setNames(c(COL_CAMP, COL_PRIO), c(LAB_CAMP, LAB_PRIO))

fig_theme <- theme_classic(base_size = 12, base_family = "Helvetica") +
  theme(panel.grid.major.y = element_line(colour = "grey85", linetype = "dashed", linewidth = 0.35),
        panel.grid.major.x = element_blank(),
        panel.grid.minor   = element_blank(),
        axis.line  = element_line(colour = "black", linewidth = 0.35),
        axis.ticks = element_line(colour = "black", linewidth = 0.35),
        axis.text.x  = element_text(colour = "black", size = 12),
        axis.text.y  = element_text(colour = "black", size = 10),
        axis.title.y = element_text(size = 11),
        legend.position = "none",
        plot.margin = margin(10, 14, 8, 8))

make_fig <- function(dt, ytitle, file) {
  dt <- copy(dt)
  dt[, label := factor(fifelse(outcome == "CC_euelection", LAB_CAMP, LAB_PRIO), levels = c(LAB_CAMP, LAB_PRIO))]
  dt[, walpha := fifelse(outcome == "CC_euelection", 1, A)]
  p <- ggplot(dt, aes(x = label, y = b)) +
    geom_hline(yintercept = 0, colour = "black", linetype = "dashed", linewidth = 0.4) +
    geom_col(aes(fill = label, colour = label), width = 0.3, alpha = A, linewidth = 0.3) +
    geom_errorbar(aes(ymin = lo, ymax = hi, colour = label, alpha = walpha), width = 0.12, linewidth = 0.55) +
    scale_fill_manual(values = cols) +
    scale_colour_manual(values = cols) +
    scale_alpha_identity() +
    scale_y_continuous(expand = expansion(mult = c(0.02, 0.08))) +
    labs(x = NULL, y = ytitle) +
    fig_theme
  ggsave(file, p, width = 5.4, height = 4.0, device = grDevices::pdf, encoding = "WinAnsi.enc", useDingbats = FALSE)
  embedFonts(file, options = "-dPDFSETTINGS=/prepress -dEmbedAllFonts=true -dSubsetFonts=true -dCompatibilityLevel=1.5")
}
make_fig(res_a, "Reduced-form effect", "results/figures/fig2a_reduced_form.pdf")
make_fig(res_b, "Shift-share effect (in SD of exposure)", "results/figures/fig2b_shiftshare.pdf")
