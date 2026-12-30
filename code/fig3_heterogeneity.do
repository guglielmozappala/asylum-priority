**********************************************************************************

* This script estimates the effect of asylum applications on the political
* priority of climate change by political orientation and by education, and
* generates panels a and b of Figure 3. It also prints to the log the p-values
* of the left-right differences from a fully interacted 2SLS model.

* Data called by this script are data/fig3.csv and data/eurobarometer.dta, which
* is built by code/eurobarometer.do. The Eurobarometer files are distributed by
* GESIS and cannot be redistributed; data/README.md lists the files to download.

**********************************************************************************

**********************************************************************************
* Set up
**********************************************************************************

version 19
clear all
set more off
set scheme stcolor

global W tot_05_temp1_pop tot_05_temp2_pop tot_05_prec1_pop tot_05_prec2_pop temp1_pop temp2_pop prec1_pop prec2_pop
global FE year cty_d age fe_reg_trend i.cty_d#c.age
* destination-year regressors (asylum applications, instrument, weather controls, regional trend)
import delimited using "data/fig3.csv", clear
compress
tempfile cells
save `cells'

* respondent-level Eurobarometer variables (built from the GESIS files by code/eurobarometer.do)
use CC_euelection CC_eu_polpriority sex cat_education unemployed left_polorientation lr10 country_d year age ///
    nationality_samecountry ///
    using "data/eurobarometer.dta" if nationality_samecountry == 1, clear
generate long _o = _n
merge m:1 country_d year using `cells', keep(master match) nogenerate
sort _o
drop _o

* squared precipitation is of order 1e-5: rescale it so that it is not dropped as collinear in subsamples
replace tot_05_prec2_pop = tot_05_prec2_pop * 1e6
replace prec2_pop = prec2_pop * 1e6
tempfile base
save `base'

**********************************************************************************
* (a) political orientation: left = 1-3, right = 8-10 on the 1-10 left-right self-placement
**********************************************************************************
keep if !missing(left_polorientation) & !missing(lr10)
generate byte grp = cond(lr10 <= 3, 0, cond(lr10 >= 8, 2, 1))

foreach y in CC_euelection CC_eu_polpriority {
    local s = cond("`y'" == "CC_euelection", "euel", "polpr")
    foreach j in 0 2 {
        ivreghdfe `y' (log_05_applic = log_05_pmigr_ctrl_prc) $W sex i.cat_education unemployed if grp == `j', ///
            absorb($FE) cluster(cty_d)
        estimates store pol_`s'`j'
        summarize `y' if e(sample), meanonly
        local r_`s'`j' = 100 / r(mean)
        display "`y' group `j': b = " %7.4f _b[log_05_applic] " (" %6.4f _se[log_05_applic] "), " ///
            %5.1f 100 * _b[log_05_applic] / r(mean) "% of mean, F = " %6.2f e(widstat) ", N = " e(N)
    }
}

* test of the difference: fully interacted 2SLS (group-specific regressor, instrument, controls and fixed effects)
drop if grp == 1
foreach j in 0 2 {
    generate X`j' = log_05_applic * (grp == `j')
    generate Z`j' = log_05_pmigr_ctrl_prc * (grp == `j')
}
foreach y in CC_euelection CC_eu_polpriority {
    ivreghdfe `y' (X0 X2 = Z0 Z2) i.grp#c.($W) i.grp#(sex unemployed i.cat_education), ///
        absorb(i.year#i.grp i.cty_d#i.grp i.age#i.grp i.fe_reg_trend#i.grp i.cty_d#i.grp#c.age) cluster(cty_d)
    summarize `y' if e(sample) & grp == 0, meanonly
    local m0 = r(mean)
    summarize `y' if e(sample) & grp == 2, meanonly
    local m2 = r(mean)
    * difference in % of the group mean (the scale of the figure); this p-value is the one reported in the text
    lincom 100 * X2 / `m2' - 100 * X0 / `m0'
    display "`y' right minus left, % of group mean: difference = " %5.1f r(estimate) ", p = " %5.3f r(p)
}

coefplot ///
    (pol_euel0, keep(log_05_applic) rename(log_05_applic = "Left-wing") rescale(`r_euel0') ///
        recast(bar) fcolor(orange%75) lcolor(orange%75) ciopts(recast(rcap) color(orange))) ///
    (pol_euel2, keep(log_05_applic) rename(log_05_applic = "Right-wing") rescale(`r_euel2') ///
        recast(bar) fcolor(orange%75) lcolor(orange%75) ciopts(recast(rcap) color(orange))) ///
    (pol_polpr0, keep(log_05_applic) rename(log_05_applic = "Left-wing") rescale(`r_polpr0') ///
        recast(bar) fcolor(dkgreen%75) lcolor(dkgreen%75) ciopts(recast(rcap) color(dkgreen%75))) ///
    (pol_polpr2, keep(log_05_applic) rename(log_05_applic = "Right-wing") rescale(`r_polpr2') ///
        recast(bar) fcolor(dkgreen%75) lcolor(dkgreen%75) ciopts(recast(rcap) color(dkgreen%75))), ///
    vertical recast(bar) ciopts(recast(rcap)) barwidth(0.3) ///
    ytitle("Effect of weather-driven asylum applications" " (% outcome mean)") ///
    yline(0, lcolor(black)) ylabel(, labsize(small) grid) xlabel(, labsize(large)) legend(off)
graph export "results/figures/fig3a_political_orientation.pdf", replace

**********************************************************************************
* (b) education: without vs with tertiary education
**********************************************************************************
use `base', clear
generate byte ter = (cat_education == 3) if cat_education < .

foreach y in CC_euelection CC_eu_polpriority {
    local s = cond("`y'" == "CC_euelection", "euel", "polpr")
    foreach j in 0 1 {
        ivreghdfe `y' (log_05_applic = log_05_pmigr_ctrl_prc) $W sex i.cat_education unemployed left_polorientation ///
            if ter == `j', absorb($FE) cluster(cty_d)
        estimates store edu_`s'`j'
        summarize `y' if e(sample), meanonly
        local r_`s'`j' = 100 / r(mean)
        display "`y' tertiary = `j': b = " %7.4f _b[log_05_applic] " (" %6.4f _se[log_05_applic] "), " ///
            %5.1f 100 * _b[log_05_applic] / r(mean) "% of mean, F = " %6.2f e(widstat) ", N = " e(N)
    }
}

coefplot ///
    (edu_euel0, keep(log_05_applic) rename(log_05_applic = "Without Tertiary Education") rescale(`r_euel0') ///
        recast(bar) fcolor(orange%75) lcolor(orange%75) ciopts(recast(rcap) color(orange))) ///
    (edu_euel1, keep(log_05_applic) rename(log_05_applic = "Tertiary Education") rescale(`r_euel1') ///
        recast(bar) fcolor(orange%75) lcolor(orange%75) ciopts(recast(rcap) color(orange))) ///
    (edu_polpr0, keep(log_05_applic) rename(log_05_applic = "Without Tertiary Education") rescale(`r_polpr0') ///
        recast(bar) fcolor(dkgreen%75) lcolor(dkgreen%75) ciopts(recast(rcap) color(dkgreen%75))) ///
    (edu_polpr1, keep(log_05_applic) rename(log_05_applic = "Tertiary Education") rescale(`r_polpr1') ///
        recast(bar) fcolor(dkgreen%75) lcolor(dkgreen%75) ciopts(recast(rcap) color(dkgreen%75))), ///
    vertical recast(bar) ciopts(recast(rcap)) barwidth(0.3) ///
    ytitle("Effect of weather-driven asylum applications" " (% outcome mean)") ///
    yline(0, lcolor(black)) ylabel(, labsize(small) grid) xlabel(, labsize(large)) ///
    legend(position(6) ring(6) col(1) row(2) size(medium) ///
        order(2 "Climate change is important in the electoral campaign for European elections" ///
              6 "Climate change is a priority for European Parliament deliberation") region(color(white)))
graph export "results/figures/fig3b_education.pdf", replace
