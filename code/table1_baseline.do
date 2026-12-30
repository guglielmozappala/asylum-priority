**********************************************************************************

* This script estimates the effect of asylum applications on the political
* priority of climate change, with OLS and 2SLS. Results are shown in Table 1.

* Data called by this script are data/table1.csv and data/eurobarometer.dta,
* which is built by code/eurobarometer.do. The Eurobarometer files are
* distributed by GESIS and cannot be redistributed; data/README.md lists the
* files to download.

**********************************************************************************

**********************************************************************************
* Set up
**********************************************************************************

version 19
clear all
set more off

global W tot_05_temp1_pop tot_05_temp2_pop tot_05_prec1_pop tot_05_prec2_pop temp1_pop temp2_pop prec1_pop prec2_pop
global C sex i.cat_education unemployed left_polorientation
global FE year cty_d age fe_reg_trend i.cty_d#c.age

* destination-year regressors (asylum applications, instrument, weather controls, regional trend)
import delimited using "data/table1.csv", clear
compress
tempfile cells
save `cells'

* respondent-level Eurobarometer variables (built from the GESIS files by code/eurobarometer.do)
use CC_euelection CC_eu_polpriority sex cat_education unemployed left_polorientation country_d year age nationality_samecountry ///
    using "data/eurobarometer.dta" if nationality_samecountry == 1, clear
generate long _o = _n
merge m:1 country_d year using `cells', keep(master match) nogenerate
sort _o
drop _o

eststo clear
foreach y in CC_euelection CC_eu_polpriority {
    eststo: reghdfe `y' log_05_applic $W $C, absorb($FE) cluster(cty_d)
    summarize `y' if e(sample), meanonly
    estadd scalar ymean = r(mean)

    eststo: ivreghdfe `y' (log_05_applic = log_05_pmigr_ctrl_prc) $W $C, absorb($FE) cluster(cty_d)
    summarize `y' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estadd scalar kpF = e(widstat)
}

esttab using "results/tables/table1_baseline.tex", replace keep(log_05_applic) coeflabels(log_05_applic "Log asylum applications") ///
    b(%9.4f) se(%9.4f) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(ymean kpF N, fmt(%9.3f %9.3f %9.0fc) labels("Mean outcome" "F-statistic" "Observations")) ///
    mtitles("OLS" "2SLS" "OLS" "2SLS") nonotes booktabs
