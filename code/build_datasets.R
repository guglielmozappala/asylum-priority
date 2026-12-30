##################################################################################

# This script builds the dataset used by each table and figure (data/table1.csv,
# data/fig1.csv and so on) from the full analysis files. Each dataset keeps only
# the observations and variables that its exhibit uses, and only variables whose
# licences allow redistribution.

# The full analysis files contain Eurobarometer data, which cannot be
# redistributed, and are not included. Therefore, this script is for
# transparency purposes only, and cannot be run with publicly available data.

##################################################################################

##################################################################################
# Set up
##################################################################################

suppressPackageStartupMessages({
  library(haven)
  library(data.table)
  library(countrycode)
})

# numbers written with 17 significant digits so that they are read back exactly
write_exact <- function(dt, file) {
  dt <- copy(dt)
  for (v in names(dt)) if (is.numeric(dt[[v]])) set(dt, j = v, value = ifelse(is.na(dt[[v]]), NA, sprintf("%.17g", dt[[v]])))
  fwrite(dt, file, na = "", quote = "auto")
  cat(sprintf("%-18s %7d rows  %s\n", basename(file), nrow(dt), paste(names(dt), collapse = " ")))
}
rd <- function(f, v) as.data.table(zap_labels(read_dta(f, col_select = all_of(v))))
cells <- function(d, keys, need, outcomes) {
  ok <- complete.cases(d[, ..need]) & Reduce(`|`, lapply(outcomes, function(y) !is.na(d[[y]])))
  unique(d[ok, ..keys])
}

W     <- c("tot_05_temp1_pop", "tot_05_temp2_pop", "tot_05_prec1_pop", "tot_05_prec2_pop",
           "temp1_pop", "temp2_pop", "prec1_pop", "prec2_pop")
CELL  <- c("log_05_applic", "log_05_pmigr_ctrl_prc", W, "fe_reg_trend")   # destination x survey year
INDIV <- c("sex", "cat_education", "unemployed", "left_polorientation", "age")
KEY   <- c("cty_d", "year")

##################################################################################
# Tables 1 and 2, Figs. 2a and 3: destination x survey-year regressors
##################################################################################
mv <- rd("data/migration_values_era5.dta",
         c(KEY, "country_d", "iso3_d", CELL, INDIV, "lr10", "nationality_samecountry", "CC_euelection", "CC_eu_polpriority",
           "CC_worldproblem", "CC_perception", "migr_euelection", "migr_eu_polpriority"))
mv <- mv[nationality_samecountry == 1]
stopifnot(mv[, lapply(.SD, uniqueN), by = KEY, .SDcols = c("country_d", "iso3_d", CELL)][, all(sapply(.SD, max) == 1), .SDcols = c("country_d", "iso3_d", CELL)])
cv <- unique(mv[, c(KEY, "country_d", "iso3_d", CELL), with = FALSE])

out <- function(c) setorderv(merge(c, cv, by = KEY), KEY)
write_exact(out(cells(mv, KEY, c(CELL, INDIV), c("CC_euelection", "CC_eu_polpriority"))), "data/table1.csv")
write_exact(out(cells(mv, KEY, c(CELL, INDIV), c("CC_worldproblem", "CC_perception", "migr_euelection",
                                                 "migr_eu_polpriority"))), "data/table2.csv")
f2a <- cells(mv, KEY, c(setdiff(CELL, "log_05_applic"), INDIV), c("CC_euelection", "CC_eu_polpriority"))
write_exact(setorderv(merge(f2a, cv[, c(KEY, "country_d", "iso3_d", "log_05_pmigr_ctrl_prc", W, "fe_reg_trend"), with = FALSE],
                            by = KEY), KEY), "data/fig2a.csv")
write_exact(out(cells(mv, KEY, c(CELL, setdiff(INDIV, "left_polorientation")), c("CC_euelection", "CC_eu_polpriority"))),
            "data/fig3.csv")

##################################################################################
# Fig. 2b: shift-share exposure (baseline 2000-2004 bilateral asylum shares x harmful-temperature days
# at the origin, summed over the survey year and the five preceding years)
##################################################################################
g <- rd("data/gravity1_era5.dta", c("iso3_o", "iso3_d", "year", "oecd_o", "applications", "d_p90_temp_pop", "d_p10_temp_pop"))
g <- g[oecd_o == 0 & !(iso3_o %in% c("BGR", "EST", "CYP", "LVA", "LTU", "MLT", "ROU", "SVN"))]
oy <- unique(g[, .(iso3_o, year, harm = as.numeric(d_p90_temp_pop) + as.numeric(d_p10_temp_pop))])
oy <- oy[!is.na(harm)]
setorder(oy, iso3_o, year)
oy[, g_ot := sapply(seq_len(.N), function(i) sum(harm[year >= year[i] - 5 & year <= year[i]])), by = iso3_o]
base <- g[year %in% 2000:2004, .(app = sum(as.numeric(applications), na.rm = TRUE)), by = .(iso3_d, iso3_o)]
base[, tot := sum(app), by = iso3_d]
base <- base[tot > 0][, share := app / tot]
Z <- merge(base[, .(iso3_d, iso3_o, share)], oy[, .(iso3_o, year, g_ot)], by = "iso3_o", allow.cartesian = TRUE)
Z <- Z[, .(shiftshare = sum(share * g_ot, na.rm = TRUE)), by = .(iso3_d, year)]
Z[iso3_d == "PRT" & year == 2018, shiftshare := NA]
f2b <- merge(cv[, c(KEY, "country_d", "iso3_d", W, "fe_reg_trend"), with = FALSE], Z, by = c("iso3_d", "year"))
f2b <- f2b[!is.na(shiftshare)]
# standardised over all national respondents of the full survey panel in these cells (as in the paper),
# including waves without the outcome questions, which data/eurobarometer.dta does not contain
zr <- merge(mv[, ..KEY], f2b[, c(KEY, "shiftshare"), with = FALSE], by = KEY)$shiftshare
f2b[, shiftshare_z := (shiftshare - mean(zr)) / sd(zr)]
write_exact(setcolorder(setorderv(f2b, KEY), c(KEY, "country_d", "iso3_d", "shiftshare", "shiftshare_z")), "data/fig2b.csv")

##################################################################################
# Table 3: formative exposure, destination x birth year x survey year
##################################################################################
EX <- c("lapplications_exp_16_24_p", "lpmigr_ctrl_prc_exp_16_24_p", "avg_temp1_pop_exp_16_24_p",
        "avg_prec1_pop_exp_16_24_p", "temp1_pop", "temp2_pop", "prec1_pop", "prec2_pop", "fe_reg_trend")
K3 <- c("cty_d", "birthyear", "year")
me <- rd("data/migration_exposure_era5.dta",
         c(K3, "country_d", EX, setdiff(INDIV, "age"), "age", "nationality_samecountry", "CC_euelection", "CC_eu_polpriority"))
me <- me[nationality_samecountry == 1]
stopifnot(me[, lapply(.SD, uniqueN), by = K3, .SDcols = c("country_d", EX)][, all(sapply(.SD, max) == 1), .SDcols = c("country_d", EX)])
t3 <- cells(me, K3, c(EX, INDIV), c("CC_euelection", "CC_eu_polpriority"))
t3 <- merge(t3, unique(me[, c(K3, "country_d", EX), with = FALSE]), by = K3)
write_exact(setorderv(t3, K3), "data/table3.csv")

##################################################################################
# Fig. 1: asylum applications to EU27 + UK, 2000-2019
#   sample = non-OECD origins used in the analysis (bilateral); oecd = OECD origins (panel c only)
##################################################################################
eu8_origins <- c("Bulgaria", "Estonia", "Cyprus", "Latvia", "Lithuania", "Malta", "Romania", "Slovenia")
eu28_iso3 <- c("AUT", "BEL", "BGR", "HRV", "CYP", "CZE", "DNK", "EST", "FIN", "FRA", "DEU", "GRC", "HUN", "IRL",
               "ITA", "LVA", "LTU", "LUX", "MLT", "NLD", "POL", "PRT", "ROU", "SVK", "SVN", "ESP", "SWE", "GBR")
grav <- as.data.table(zap_labels(read_dta("data/unhcr_gravity.dta")))
grav[, `:=`(year = as.integer(year), country_o = as.character(country_o))]
smp <- grav[eu_d %in% 1 & oecd_o == 0 & year >= 2000 & year <= 2019 &
            country_o != "South Korea" & !country_o %in% eu8_origins,
            .(origins = "sample", iso3_o = as.character(iso3_o), iso3_d = as.character(iso3_d), year, applications)]
asy <- as.data.table(zap_labels(read_dta("data/unhcr_asylum.dta")))
oecd <- asy[iso3_d %in% eu28_iso3 & year <= 2019 & oecd_o == 1,
            .(origins = "oecd", iso3_o = as.character(iso3_o), iso3_d = as.character(iso3_d), year = as.integer(year), applications)]
write_exact(setorder(rbind(smp, oecd), origins, iso3_o, iso3_d, year), "data/fig1.csv")

##################################################################################
# Extended Data Figs. 2 and 3: GDELT media counts and predicted weather-driven applications
##################################################################################
gv <- rd("data/gravity2_era5.dta", c("iso3_o", "iso3_d", "year", "oecd_o", "eu_d", "lapplications",
                                     "plmigr_ctrl_prc", "temp1_gs_mix", "prec1_gs_mix"))
gv <- gv[oecd_o == 0 & eu_d == 1]
gv[, `:=`(o = as.character(iso3_o), d = as.character(iso3_d), year = as.integer(year))]
stopifnot(!anyDuplicated(gv[, .(o, d, year)]))
gv[, e := fifelse(is.na(plmigr_ctrl_prc), 0, exp(plmigr_ctrl_prc))]   # predicted flow in levels, missing = 0
# bilateral six-year window: W_odt = sum_{k=0..5} exp(plmigr_ctrl_prc_{od,t-k})
grid <- unique(gv[, .(o, d)])[, .(year = 2010:2019), by = .(o, d)]
grid <- merge(grid, gv[, .(o, d, year, e)], by = c("o", "d", "year"), all.x = TRUE)
grid[is.na(e), e := 0]
setkey(grid, o, d, year)
grid[, W := frollsum(e, 6, align = "right"), by = .(o, d)]
win <- grid[year >= 2015 & W > 0, .(o, d, year, W)]

fc <- c(KV = "XKX", OD = "SSD", UK = "GBR", GZ = "PSE", WE = "PSE")   # FIPS codes countrycode does not map
fips <- function(v) countrycode(v, "fips", "iso3c", custom_match = fc, warn = FALSE)
V <- c("n_all", "n_all_climhaz", "n_mig", "n_mig_climhaz")
mb <- fread("data/media_bilateral_dot.csv", na.strings = "", select = c("dest", "origin", "year", V))
mb[, `:=`(o = fips(origin), d = fips(dest))]
mb <- mb[!is.na(o) & !is.na(d), lapply(.SD, sum), by = .(d, o, year), .SDcols = V]
md <- fread("data/media_dest_year.csv", na.strings = "", select = c("dest", "year", "n_ref", "n_ref_climhaz"))
md[, d := fips(dest)]
stopifnot(!anyNA(md$d))

# destination-year (panel a): predicted applications summed over origins; refugee articles
dy <- win[, .(pred = sum(W)), by = .(d, year)]
dy <- merge(dy, md[year %in% 2015:2019, .(d, year, n_ref, n_ref_climhaz)], by = c("d", "year"))
# origin-destination-year: gravity cells with applications in t, 2015-2019
bx <- gv[year >= 2015 & year <= 2019 & !is.na(lapplications) & !is.na(plmigr_ctrl_prc),
         .(o, d, year, temp = temp1_gs_mix, prec = prec1_gs_mix)]
bx <- merge(bx, win, by = c("o", "d", "year"))
bx <- merge(bx, mb, by = c("d", "o", "year"), all.x = TRUE)
for (v in V) set(bx, which(is.na(bx[[v]])), v, 0)

ed2 <- rbind(dy[, .(panel = "a", o = NA_character_, d, year, W = pred, n_ref, n_ref_climhaz, n_mig_climhaz = NA_real_)],
             bx[, .(panel = "b", o, d, year, W, n_ref = NA_real_, n_ref_climhaz = NA_real_, n_mig_climhaz)])
write_exact(setorder(ed2, panel, d, o, year, na.last = FALSE), "data/edfig2.csv")
ed3 <- bx[!is.na(temp) & !is.na(prec), .(o, d, year, W, temp, prec, n_all, n_mig, n_all_climhaz, n_mig_climhaz)]
write_exact(setorder(ed3, d, o, year), "data/edfig3.csv")
