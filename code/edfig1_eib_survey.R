##################################################################################

# This script generates Extended Data Figure 1, the share of respondents who
# think that climate change influences migration into their country, by EU
# member state, from the 2019 EIB Climate Survey.

# Data called by this script are in data/eib_climate_survey_2019.dta. The EIB
# Climate Survey cannot be redistributed; data/README.md explains how to obtain
# it.

##################################################################################

##################################################################################
# Set up
##################################################################################

suppressPackageStartupMessages({
  library(haven)
  library(dplyr)
  library(ggplot2)
})

out_file    <- "results/figures/edfig1_eib_survey.pdf"
font_family <- "Helvetica"
no_side_max <- 40          # length of the "No" side of the axis, in %
fig_w_mm    <- 120
fig_h_mm    <- 117
size_txt    <- 6.5
size_axis   <- 6
col_already <- "#683071"
col_future  <- "#C4A7CA"
col_no      <- "#848484"
lab_already <- "Yes, it’s already happening now"
lab_future  <- "Yes, it may happen in the future"
lab_no      <- "No, it won’t happen"

##################################################################################
# 1. shares by country (country weights) and for the EU (EU weights)
##################################################################################
eib <- read_dta("data/eib_climate_survey_2019.dta", col_select = c(country, q9, wght1, wght2))
stopifnot(all(eib$q9 %in% 1:3))
eib <- eib |>
  filter(!country %in% c(1, 2)) |>                     # United States and China
  mutate(country = as.character(as_factor(country)),
         country = recode(country, "UK" = "United Kingdom", "The Netherlands" = "Netherlands"))

share_tab <- function(df, w) {
  df |> summarise(n_resp  = n(),
                  already = sum({{ w }} * (q9 == 1)) / sum({{ w }}),
                  future  = sum({{ w }} * (q9 == 2)) / sum({{ w }}),
                  no      = sum({{ w }} * (q9 == 3)) / sum({{ w }}),
                  .groups = "drop")
}
cty <- eib |> group_by(country) |> share_tab(wght1) |>
  mutate(yes = already + future) |> arrange(already, yes) |> mutate(y = row_number())
eu <- eib |> share_tab(wght2) |>
  mutate(country = "EU27 + UK", yes = already + future, y = nrow(cty) + 1.6)
plot_df <- bind_rows(cty, eu)

##################################################################################
# 2. figure
##################################################################################
lv <- c(lab_no, lab_already, lab_future)
bar_h <- 0.74
rects <- bind_rows(
  plot_df |> transmute(y, xmin = -100 * no, xmax = 0, answer = lab_no),
  plot_df |> transmute(y, xmin = 0, xmax = 100 * already, answer = lab_already),
  plot_df |> transmute(y, xmin = 100 * already, xmax = 100 * yes, answer = lab_future)
) |> mutate(answer = factor(answer, levels = lv))
x_lab_col <- 104
pt <- ggplot2::.pt
y_labels <- parse(text = ifelse(plot_df$country == "EU27 + UK",
                                sprintf('bold("%s")', plot_df$country),
                                sprintf('"%s"', plot_df$country)))

fig <- ggplot(rects) +
  geom_rect(aes(xmin = xmin, xmax = xmax, ymin = y - bar_h / 2, ymax = y + bar_h / 2, fill = answer),
            colour = "white", linewidth = 0.15) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "black", linewidth = 0.3) +
  geom_text(data = plot_df,
            aes(x = x_lab_col, y = y, label = sprintf("%.0f", 100 * yes),
                fontface = ifelse(country == "EU27 + UK", "bold", "plain")),
            hjust = 0, family = font_family, size = size_txt / pt, colour = "black") +
  annotate("text", x = x_lab_col, y = max(plot_df$y) + 0.75, label = "Total\nyes (%)",
           hjust = 0, vjust = 0, lineheight = 0.9, family = font_family, size = size_axis / pt) +
  scale_fill_manual(values = setNames(c(col_no, col_already, col_future), lv), breaks = lv) +
  scale_x_continuous(breaks = seq(-floor(no_side_max / 25) * 25, 100, 25),
                     labels = function(x) sprintf("%d", abs(as.integer(x))),
                     expand = expansion(mult = c(0.01, 0))) +
  scale_y_continuous(breaks = plot_df$y, labels = y_labels, expand = expansion(add = c(0.6, 0.6))) +
  coord_cartesian(xlim = c(-no_side_max, 100), clip = "off") +
  labs(title = "Do you think climate change influences migration in your country?",
       x = "Share of respondents (%)", y = NULL) +
  guides(fill = guide_legend(nrow = 1, byrow = TRUE, keywidth = unit(2.6, "mm"), keyheight = unit(2.6, "mm"))) +
  theme_minimal(base_family = font_family, base_size = size_txt) +
  theme(panel.grid.major = element_blank(),
        panel.grid.minor = element_blank(),
        axis.line.x  = element_line(colour = "black", linewidth = 0.3),
        axis.ticks.x = element_line(colour = "black", linewidth = 0.3),
        axis.ticks.length.x = unit(0.8, "mm"),
        axis.text.x  = element_text(colour = "black", size = size_axis),
        axis.text.y  = element_text(colour = "black", size = size_txt, margin = margin(r = 1.5, unit = "mm")),
        axis.title.x = element_text(colour = "black", size = size_axis, margin = margin(t = 1.5, unit = "mm")),
        plot.title.position = "plot",
        plot.title = element_text(colour = "black", size = size_txt + 1, face = "bold", hjust = 0.5,
                                  margin = margin(b = 2, unit = "mm")),
        legend.position = "top",
        legend.justification = "center",
        legend.title = element_blank(),
        legend.text  = element_text(colour = "black", size = size_txt, margin = margin(l = 1, r = 3, unit = "mm")),
        legend.margin = margin(0, 0, 0, 0),
        legend.box.spacing = unit(3.5, "mm"),
        plot.margin = margin(2, 10, 1.5, 1, unit = "mm"))

ggsave(out_file, fig, width = fig_w_mm, height = fig_h_mm, units = "mm",
       device = grDevices::pdf, encoding = "WinAnsi.enc", useDingbats = FALSE)
embedFonts(out_file, options = "-dPDFSETTINGS=/prepress -dEmbedAllFonts=true -dSubsetFonts=true -dCompatibilityLevel=1.5")

cat(sprintf("EU27 + UK: already %.1f%%, future %.1f%%, no %.1f%%, yes %.1f%%\n",
            100 * eu$already, 100 * eu$future, 100 * eu$no, 100 * eu$yes))
cat(sprintf("Countries: yes from %.1f%% (%s) to %.1f%% (%s)\n",
            100 * min(cty$yes), cty$country[which.min(cty$yes)], 100 * max(cty$yes), cty$country[which.max(cty$yes)]))
