##################################################################################

# This script generates Figure 1, the map and time series of asylum applications
# from non-OECD origin countries to the EU27 and the United Kingdom between 2000
# and 2019.

# Data called by this script are in data/fig1.csv.

##################################################################################

##################################################################################
# Set up
##################################################################################

suppressPackageStartupMessages({
  library(dplyr)
  library(sf)
  library(rnaturalearth)
  library(ggplot2)
  library(scales)
  library(cowplot)
})
sf_use_s2(FALSE)

out_file <- "results/figures/fig1_asylum_map.pdf"
font_family <- "Helvetica"

##################################################################################
# 1. data
##################################################################################
f1 <- read.csv("data/fig1.csv", na.strings = "", stringsAsFactors = FALSE)

# estimation sample: EU27 + UK destinations, non-OECD origins, 2000-2019
smp <- f1 |> filter(origins == "sample")

tot <- bind_rows(
  smp |> group_by(iso3 = iso3_o) |> summarise(total = sum(applications)) |> mutate(role = "origin"),
  smp |> group_by(iso3 = iso3_d) |> summarise(total = sum(applications)) |> mutate(role = "destination")
) |>
  filter(!(iso3 == "HRV" & role == "origin"))   # Croatia is shown as a destination
stopifnot(!anyDuplicated(tot$iso3))

ts <- smp |> group_by(year) |> summarise(sample = sum(applications)) |>
  left_join(f1 |> filter(origins == "oecd") |> group_by(year) |> summarise(oecd = sum(applications)), by = "year")
stopifnot(!anyNA(ts))

##################################################################################
# 2. map settings
##################################################################################
fig_w_mm  <- 180
size_txt  <- 7
size_tick <- 6.5

lon_0_world <- 11
crs_world  <- sprintf("+proj=eqearth +lon_0=%s +datum=WGS84 +units=m +no_defs", lon_0_world)
crs_europe <- 3035
eu_xlim <- c(2.55e6, 6.70e6)
eu_ylim <- c(1.30e6, 5.45e6)

breaks_n   <- c(0, 1e2, 1e3, 1e4, 1e5, 1e6, Inf)
n_class    <- length(breaks_n) - 1
boundaries <- breaks_n[2:n_class]
pal_origin <- c("#CBD8EF", "#A0B4D7", "#7790BF", "#4C6EA9", "#054D98", "#002C94")
pal_dest   <- c("#F6CECE", "#DFA4A4", "#C77B7B", "#AD5252", "#922626", "#710000")
col_na     <- "#EBEBEB"
col_border <- "#FFFFFF"
col_bloc   <- "#3A3A3A"
col_oecd   <- "#9A9A9A"

world <- ne_countries(scale = "medium", returnclass = "sf") |>
  filter(admin != "Antarctica") |>
  select(admin, iso_a3_eh) |>
  st_break_antimeridian(lon_0 = lon_0_world) |>
  mutate(key = case_when(
    admin == "Somaliland"      ~ "SOM",
    admin == "Northern Cyprus" ~ "CYP",
    admin == "Kosovo"          ~ "SRB",   # UNHCR's Serbia includes Kosovo
    admin == "Aland"           ~ "FIN",
    TRUE                       ~ iso_a3_eh))

# French overseas departments are drawn as not in the sample
fra <- world |> filter(admin == "France") |> st_cast("POLYGON", warn = FALSE)
fra$key[st_coordinates(suppressWarnings(st_centroid(fra)))[, "Y"] <= 35] <- "FRA_overseas"
world <- bind_rows(world |> filter(admin != "France"), fra)

tot <- tot |>
  mutate(class = cut(total, breaks_n, right = FALSE, labels = FALSE),
         fill_col = ifelse(role == "origin", pal_origin[class], pal_dest[class]))
miss <- setdiff(tot$iso3, world$key)
if (length(miss)) message("no map polygon for: ", paste(miss, collapse = ", "))

shp <- world |>
  left_join(tot, by = c("key" = "iso3")) |>
  mutate(fill_col = ifelse(is.na(fill_col), col_na, fill_col))
bloc <- shp |> filter(role == "destination") |> st_union() |> st_sf()

##################################################################################
# 3. panels
##################################################################################
shp_w  <- st_transform(shp, crs_world)
bloc_w <- st_transform(bloc, crs_world)
bb_w   <- st_bbox(shp_w)
p_world <- ggplot() +
  geom_sf(data = shp_w, aes(fill = fill_col), colour = col_border, linewidth = 0.08) +
  geom_sf(data = bloc_w, fill = NA, colour = col_bloc, linewidth = 0.15) +
  scale_fill_identity() +
  coord_sf(crs = crs_world, datum = NA, expand = FALSE,
           xlim = bb_w[c("xmin", "xmax")], ylim = bb_w[c("ymin", "ymax")]) +
  theme_void(base_family = font_family) +
  theme(plot.margin = margin(0, 0, 0, 0))

shp_e  <- st_transform(shp, crs_europe)
bloc_e <- st_transform(bloc, crs_europe)
# Luxembourg and Malta are too small at this scale: mark them with a circle
micro <- shp_e |>
  filter(key %in% c("LUX", "MLT"), role == "destination") |>
  st_cast("MULTIPOLYGON", warn = FALSE) |>
  st_cast("POLYGON", warn = FALSE) |>
  mutate(area = as.numeric(st_area(geometry))) |>
  group_by(key) |> slice_max(area, n = 1) |> ungroup()
micro <- suppressWarnings(st_point_on_surface(micro))
p_eur <- ggplot() +
  geom_sf(data = shp_e, aes(fill = fill_col), colour = col_border, linewidth = 0.15) +
  geom_sf(data = bloc_e, fill = NA, colour = col_bloc, linewidth = 0.3) +
  geom_sf(data = micro, aes(fill = fill_col), shape = 21, size = 1.6, colour = col_bloc, stroke = 0.3) +
  scale_fill_identity() +
  coord_sf(crs = crs_europe, datum = NA, expand = FALSE, xlim = eu_xlim, ylim = eu_ylim) +
  theme_void(base_family = font_family) +
  theme(panel.border = element_rect(fill = NA, colour = "black", linewidth = 0.3),
        plot.margin = margin(0, 0, 0, 0))

leg_bar <- function(pal, classes, title) {
  tiles <- data.frame(xmin = classes - 1, xmax = classes, fill = pal[classes])
  bnd <- data.frame(x = seq_along(boundaries), lab = comma(boundaries)) |>
    filter(x > min(classes) - 1, x < max(classes))
  ggplot() +
    geom_rect(data = tiles, aes(xmin = xmin, xmax = xmax, ymin = 0, ymax = 1, fill = fill),
              colour = "white", linewidth = 0.3) +
    geom_segment(data = bnd, aes(x = x, xend = x, y = 0, yend = -0.22), colour = "black", linewidth = 0.25) +
    geom_text(data = bnd, aes(x = x, y = -0.42, label = lab), vjust = 1,
              family = font_family, size = size_tick / .pt, colour = "black") +
    annotate("text", x = 0, y = 1.35, label = title, hjust = 0, vjust = 0,
             family = font_family, size = size_txt / .pt, colour = "black") +
    scale_fill_identity() +
    scale_x_continuous(limits = c(-0.05, n_class + 0.5), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-1.5, 2.6), expand = c(0, 0)) +
    theme_void(base_family = font_family) +
    theme(plot.margin = margin(0, 0, 0, 0))
}
cls_range <- function(r) { k <- tot$class[tot$role == r]; min(k):max(k) }
leg_o <- leg_bar(pal_origin, cls_range("origin"), "Asylum applications sent by origin country, 2000–2019")
leg_d <- leg_bar(pal_dest, cls_range("destination"), "Asylum applications received by destination country, 2000–2019")

ts_long <- bind_rows(
  data.frame(year = ts$year, ymin = 0, ymax = ts$sample / 1e3, grp = "sample"),
  data.frame(year = ts$year, ymin = ts$sample / 1e3, ymax = (ts$sample + ts$oecd) / 1e3, grp = "oecd"))
y_band <- (ts$sample[ts$year == 2001] + ts$oecd[ts$year == 2001] / 2) / 1e3
lab_size <- size_tick / .pt
p_ts <- ggplot() +
  geom_ribbon(data = ts_long, aes(x = year, ymin = ymin, ymax = ymax, fill = grp), colour = NA) +
  scale_fill_manual(values = c(sample = pal_origin[2], oecd = col_oecd), guide = "none") +
  annotate("text", x = 2000.8, y = 110, label = "Non\u00adOECD origins",
           hjust = 0, vjust = 0, family = font_family, size = lab_size) +
  annotate("segment", x = 2001, xend = 2002.6, y = y_band, yend = 800, linewidth = 0.2) +
  annotate("text", x = 2002.8, y = 800, label = "OECD origins", hjust = 0, vjust = 0.5,
           family = font_family, size = lab_size) +
  scale_x_continuous(breaks = c(2000, 2005, 2010, 2015, 2019), expand = expansion(mult = c(0.01, 0.02))) +
  scale_y_continuous(labels = comma, breaks = seq(0, 1500, 500), limits = c(0, 1500), expand = c(0, 0)) +
  labs(x = NULL, y = "Asylum applications (thousands)") +
  theme_minimal(base_family = font_family, base_size = size_tick) +
  theme(panel.grid = element_blank(),
        axis.line = element_line(colour = "black", linewidth = 0.25),
        axis.ticks = element_line(colour = "black", linewidth = 0.25),
        axis.ticks.length = unit(0.8, "mm"),
        axis.text = element_text(colour = "black", size = size_tick),
        axis.title.y = element_text(colour = "black", size = size_tick, margin = margin(r = 2)),
        plot.margin = margin(1, 2, 0, 0))

##################################################################################
# 4. layout (mm grid) and export
##################################################################################
asp_w   <- unname((bb_w["ymax"] - bb_w["ymin"]) / (bb_w["xmax"] - bb_w["xmin"]))
asp_e   <- diff(eu_ylim) / diff(eu_xlim)
lab_pad <- 4
a_w <- fig_w_mm - lab_pad; a_h <- a_w * asp_w
b_w <- 82;                 b_h <- b_w * asp_e
gap <- 4
fig_h_mm <- a_h + gap + b_h + 1
rx <- function(mm) mm / fig_w_mm
ry <- function(mm) mm / fig_h_mm
b_y0   <- 0.5
b_top  <- b_y0 + b_h
a_y0   <- b_top + gap
col_x0 <- lab_pad + b_w + 6
col_w  <- fig_w_mm - col_x0 - 1
leg_h  <- 13
c_top  <- b_top - 2 * leg_h - 9
c_h    <- c_top - b_y0

fig <- ggdraw(xlim = c(0, 1), ylim = c(0, 1)) +
  draw_plot(p_world, x = rx(lab_pad), y = ry(a_y0), width = rx(a_w), height = ry(a_h)) +
  draw_plot(p_eur,   x = rx(lab_pad), y = ry(b_y0), width = rx(b_w), height = ry(b_h)) +
  draw_plot(leg_o,   x = rx(col_x0 + 4), y = ry(b_top - leg_h),         width = rx(col_w - 4), height = ry(leg_h)) +
  draw_plot(leg_d,   x = rx(col_x0 + 4), y = ry(b_top - 2 * leg_h - 2), width = rx(col_w - 4), height = ry(leg_h)) +
  draw_plot(p_ts,    x = rx(col_x0), y = ry(b_y0), width = rx(col_w), height = ry(c_h)) +
  draw_label("a", x = rx(0.5), y = ry(a_y0 + a_h), hjust = 0, vjust = 1,
             fontfamily = font_family, fontface = "bold", size = 8) +
  draw_label("b", x = rx(0.5), y = ry(b_top), hjust = 0, vjust = 1,
             fontfamily = font_family, fontface = "bold", size = 8) +
  draw_label("c", x = rx(col_x0 - 3), y = ry(c_top), hjust = 0, vjust = 1,
             fontfamily = font_family, fontface = "bold", size = 8) +
  theme(plot.background = element_rect(fill = "white", colour = NA))

ggsave(out_file, fig, width = fig_w_mm / 25.4, height = fig_h_mm / 25.4,
       device = grDevices::pdf, encoding = "WinAnsi.enc", useDingbats = FALSE)
embedFonts(out_file, options = "-dPDFSETTINGS=/prepress -dEmbedAllFonts=true -dSubsetFonts=true -dCompatibilityLevel=1.5")
cat("Total applications, 2000-2019:", format(sum(smp$applications), big.mark = ","), "\n")
cat("Origins:", sum(tot$role == "origin"), " Destinations:", sum(tot$role == "destination"), "\n")
