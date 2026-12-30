**********************************************************************************

* This script builds the Eurobarometer respondent file data/eurobarometer.dta
* from the 14 Eurobarometer waves that ask at least one of the outcome
* questions. The file is used by the scripts of Tables 1-3 and Figures 2 and 3.

* The Eurobarometer files are distributed by GESIS and cannot be redistributed;
* data/README.md lists the files to download. Save them in data/gesis/ before
* running this script.

**********************************************************************************

**********************************************************************************
* Set up
**********************************************************************************

version 19
clear all
set more off

* EU28 in the order of the nationality question (QD1 / Q1)
local eu28 `" "Belgium" "Denmark" "Germany" "Greece" "Spain" "France" "Ireland" "Italy" "Luxembourg" "Netherlands" "Portugal" "United Kingdom" "Austria" "Sweden" "Finland" "Cyprus" "Czech Republic" "Estonia" "Hungary" "Latvia" "Lithuania" "Malta" "Poland" "Slovakia" "Slovenia" "Bulgaria" "Romania" "Croatia" "'

**********************************************************************************
* Eurobarometer 69.2 (2008)
**********************************************************************************

u "data/gesis/ZA4744_v5-0-0.dta", clear

decode v6, g(str_country)
g wave = "69.2"
g year = 2008

g sex = 1 if v767==1
replace sex = 0 if v767==2
g age = v768
g cat_education = 1 if inrange(v766,1,2)
replace cat_education = 2 if inrange(v766,3,6)
replace cat_education = 3 if inrange(v766,7,9)
replace cat_education = 4 if v766==10
replace cat_education = 5 if v766==11
g unemployed = (v771==3)
g left_polorientation = (v762==1) if v762!=.
g lr10 = v761 if inrange(v761,1,10)

* nationality: v54-v80 follow the order of `eu28', v82 is Croatia, v83 Turkish Cypriot
forvalues k = 1/27 {
	g nat_`k' = v`=53+`k''
}
.
g nat_28 = v82
g nat_29 = v83

g CC_perception = v705
g CC_worldproblem = v685
g CC_euelection = (v514==10)
g migr_euelection = (v514==7)

keep str_country wave year sex age cat_education unemployed left_polorientation lr10 nat_* CC_* migr_*
tempfile w692
save `w692'

**********************************************************************************
* Eurobarometer 70.1 (2008)
**********************************************************************************

u "data/gesis/ZA4819_v3-0-2.dta", clear

decode v6, g(str_country)
g wave = "70.1"
g year = 2008

g sex = 1 if v670==1
replace sex = 0 if v670==2
g age = v671
g unemployed = (v477==3) if v477!=.
g lr10 = v664 if inrange(v664,1,10)

forvalues k = 1/27 {
	g nat_`k' = v`=53+`k''
}
.
g nat_28 = v82
g nat_29 = v83

g CC_euelection = (v356==10)
g migr_euelection = (v356==7)
g CC_eu_polpriority = v403 if inlist(v403,0,1)
g migr_eu_polpriority = v411 if inlist(v411,0,1)

keep str_country wave year sex age unemployed lr10 nat_* CC_* migr_*
tempfile w701
save `w701'

**********************************************************************************
* Eurobarometer 71.1 (2009)
**********************************************************************************

u "data/gesis/ZA4971_v4-0-0.dta", clear

decode v6, g(str_country)
g wave = "71.1"
g year = 2009

g sex = 1 if v644==1
replace sex = 0 if v644==2
g age = v645
g cat_education = 1 if inrange(v643,1,2)
replace cat_education = 2 if inrange(v643,3,6)
replace cat_education = 3 if inrange(v643,7,9)
replace cat_education = 4 if v643==10
replace cat_education = 5 if v643==11
g unemployed = (v648==3)
g left_polorientation = (v639==1) if v639!=.
g lr10 = v638 if inrange(v638,1,10)

forvalues k = 1/27 {
	g nat_`k' = v`=53+`k''
}
.
g nat_28 = v82
g nat_29 = v83

g CC_perception = v522
g CC_worldproblem = v500
g CC_euelection = (v438==10)
g migr_euelection = (v438==7)
g CC_eu_polpriority = v377 if inlist(v377,0,1)
g migr_eu_polpriority = v385 if inlist(v385,0,1)

keep str_country wave year sex age cat_education unemployed left_polorientation lr10 nat_* CC_* migr_*
tempfile w711
save `w711'

**********************************************************************************
* Eurobarometer 75.4 (2011)
**********************************************************************************

u "data/gesis/ZA5564_v3-0-1.dta", clear

decode v6, g(str_country)
g wave = "75.4"
g year = 2011

g sex = 1 if v594==1
replace sex = 0 if v594==2
g age = v595
* code 7 (left school at 20) is not assigned in the original coding and stays missing
g cat_education = 1 if inrange(v593,1,2)
replace cat_education = 2 if inrange(v593,3,6)
replace cat_education = 3 if inrange(v593,8,9)
replace cat_education = 4 if v593==10
replace cat_education = 5 if v593==11
g unemployed = (v598==3)

* nationality: v50-v76 follow the order of `eu28' (no Croatia)
forvalues k = 1/27 {
	g nat_`k' = v`=49+`k''
}
.

g CC_perception = v557
g CC_worldproblem = v535

keep str_country wave year sex age cat_education unemployed nat_* CC_*
tempfile w754
save `w754'

**********************************************************************************
* Eurobarometer 77.4 (2012) to 91.3 (2019): same names for the covariates
**********************************************************************************

local f774 "ZA5613_v3-0-0"
local f782 "ZA5686_v3-0-0"
local f795 "ZA5875_v2-1-0"
local f802 "ZA5877_v2-0-0"
local f824 "ZA5933_v6-0-0"
local f834 "ZA6595_v3-0-0"
local f871 "ZA6861_v1-2-0"
local f892 "ZA7482_v1-0-0"
local f901 "ZA7484_v1-0-0"
local f913 "ZA7572_v1-0-0"

foreach w in 774 782 795 802 824 834 871 892 901 913 {

	u "data/gesis/`f`w''.dta", clear

	decode country, g(str_country)
	g wave = substr("`w'",1,2) + "." + substr("`w'",3,1)
	g year = 2012 if inlist(`w',774,782)
	replace year = 2013 if inlist(`w',795,802)
	replace year = 2014 if `w'==824
	replace year = 2015 if `w'==834
	replace year = 2017 if `w'==871
	replace year = 2018 if inlist(`w',892,901)
	replace year = 2019 if `w'==913

	g sex = 1 if d10==1
	replace sex = 0 if d10==2
	g age = d11

	* education: d8r2 coded 1-3/10/11 in 77.4-87.1, 1-5 in 80.2 and from 89.2; not used in 78.2
	g cat_education = .
	if inlist(`w',774,795,824,834,871) {
		replace cat_education = d8r2 if inlist(d8r2,1,2,3)
		replace cat_education = 4 if d8r2==10
		replace cat_education = 5 if d8r2==11
	}
	if inlist(`w',802,892,901,913) {
		replace cat_education = d8r2 if inrange(d8r2,1,5)
	}

	* unemployed: a missing d15a counts as 0 in 83.4, 87.1 and 91.3
	if inlist(`w',834,871,913) g unemployed = (d15a==3)
	else g unemployed = (d15a==3) if d15a!=.

	* left-right self-placement: not asked in 80.2
	g left_polorientation = .
	g lr10 = .
	cap replace left_polorientation = (d1r1==1) if d1r1!=.
	cap replace lr10 = d1 if inrange(d1,1,10)

	* nationality: q1_1-q1_28 follow the order of `eu28' (no Croatia in 77.4)
	forvalues k = 1/28 {
		cap g nat_`k' = q1_`k'
	}
	.
	* 82.4: the original coding never assigns Belgian nationality
	if `w'==824 replace nat_1 = .

	* outcomes: each wave asks a subset of the six questions
	foreach y in CC_perception CC_worldproblem CC_euelection migr_euelection CC_eu_polpriority migr_eu_polpriority {
		g `y' = .
	}
	.
	if inlist(`w',802,834) {
		replace CC_perception = qa2
		replace CC_worldproblem = qa1b_1
	}
	if `w'==871 {
		replace CC_perception = qc2
		replace CC_worldproblem = qc1b_1
	}
	if `w'==913 {
		replace CC_perception = qb2
		replace CC_worldproblem = qb1b_1
	}
	if `w'==774 {
		replace CC_eu_polpriority = (qp6a==3)
		replace migr_eu_polpriority = (qp6a==12)
	}
	if inlist(`w',782,824) {
		replace CC_eu_polpriority = (qp9a==3)
		replace migr_eu_polpriority = (qp9a==12)
	}
	if `w'==795 {
		replace CC_eu_polpriority = (qp15a==3)
		replace migr_eu_polpriority = (qp15a==12)
	}
	if `w'==892 {
		replace CC_euelection = (qa11a==5)
		replace migr_euelection = (qa11a==1)
	}
	if `w'==901 {
		replace CC_euelection = (qa10a==5)
		replace migr_euelection = (qa10a==1)
		replace CC_eu_polpriority = (qa13a==7)
		replace migr_eu_polpriority = (qa13a==1)
	}

	keep str_country wave year sex age cat_education unemployed left_polorientation lr10 nat_* CC_* migr_*
	tempfile w`w'
	save `w`w''
}
.

**********************************************************************************
* Append the waves
**********************************************************************************

u `w692', clear
foreach w in 701 711 754 774 782 795 802 824 834 871 892 901 913 {
	append using `w`w''
}
.

* Country names
replace str_country = substr(str_country, strpos(str_country,"- ")+2, .) if strpos(str_country,"- ")
replace str_country = "Spain" if str_country=="ES -Spain"
replace str_country = "Germany" if strpos(str_country,"Germany")
replace str_country = "United Kingdom" if strpos(str_country,"Britain") | strpos(str_country,"Northern Ireland")
replace str_country = "Cyprus" if strpos(str_country,"Cyprus")
replace str_country = "Netherlands" if str_country=="The Netherlands"

g eu = 0
foreach c of local eu28 {
	replace eu = 1 if str_country=="`c'"
}
.
keep if eu==1

* Respondent holds the nationality of the survey country
g nationality_samecountry = 0
forvalues k = 1/28 {
	replace nationality_samecountry = 1 if nat_`k'==1 & str_country==`"`: word `k' of `eu28''"'
}
.
replace nationality_samecountry = 1 if nat_29==1 & str_country=="Cyprus"

* Clean
replace age = . if age==0
g birthyear = year - age
replace CC_perception = . if CC_perception==11 | CC_perception>=.

ren str_country country_d
keep country_d year wave sex age birthyear cat_education unemployed left_polorientation lr10 nationality_samecountry ///
	CC_euelection CC_eu_polpriority CC_worldproblem CC_perception migr_euelection migr_eu_polpriority
order country_d year wave
compress

save "data/eurobarometer.dta", replace
