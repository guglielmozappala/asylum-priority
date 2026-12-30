**********************************************************************************

* This script estimates the effect of asylum applications received while the
* respondent was aged 16 to 24 on the political priority of climate change, with
* OLS and 2SLS. Results are shown in Table 3.

* Data called by this script are data/table3.csv and data/eurobarometer.dta,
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
set maxvar 32767

global W avg_temp1_pop_exp_16_24_p avg_prec1_pop_exp_16_24_p temp1_pop temp2_pop prec1_pop prec2_pop
global C sex i.cat_education unemployed left_polorientation
global FE cty_d year birthyear age fe_reg_trend i.cty_d#c.age

* destination x birth-cohort x year regressors (applications and instrument at ages 16-24, weather controls,
* regional trend)
import delimited using "data/table3.csv", clear
compress
tempfile cells
save `cells'

* respondent-level Eurobarometer variables (built from the GESIS files by code/eurobarometer.do)
use CC_euelection CC_eu_polpriority sex cat_education unemployed left_polorientation country_d year birthyear age ///
    nationality_samecountry ///
    using "data/eurobarometer.dta" if nationality_samecountry == 1, clear
generate long _o = _n
merge m:1 country_d birthyear year using `cells', keep(master match) nogenerate
sort _o
drop _o

eststo clear
foreach y in CC_euelection CC_eu_polpriority {
    eststo: reghdfe `y' lapplications_exp_16_24_p $W $C, absorb($FE) cluster(country_d)
    summarize `y' if e(sample), meanonly
    estadd scalar ymean = r(mean)

    eststo: ivreghdfe `y' (lapplications_exp_16_24_p = lpmigr_ctrl_prc_exp_16_24_p) $W $C, absorb($FE) cluster(country_d)
    summarize `y' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estadd scalar kpF = e(widstat)
}

esttab using "results/tables/table3_formative_exposure.tex", replace keep(lapplications_exp_16_24_p) coeflabels(lapplications_exp_16_24_p "Log asylum applications, ages 16-24") ///
    b(%9.4f) se(%9.4f) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(ymean kpF N, fmt(%9.3f %9.3f %9.0fc) labels("Mean outcome" "F-statistic" "Observations")) ///
    mtitles("OLS" "2SLS" "OLS" "2SLS") nonotes booktabs
