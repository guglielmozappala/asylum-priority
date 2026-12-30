# Data

This folder holds the input data of every exhibit. The files that can be redistributed are included; the others are described below so that they can be obtained.

## Included: one dataset per exhibit

Each exhibit of the main text and Extended Data has its own input file, named after the exhibit. A file holds only the observations and variables that its exhibit uses, and only variables whose licences allow redistribution (UNHCR, ERA5, CEPII Gravity, GDELT). The files are written by `code/build_datasets.R` from the full analysis files listed under "Not included"; numbers are stored with 17 significant digits, so the exhibits reproduce exactly.

| File | Unit (rows) | Variables | Exhibit |
|---|---|---|---|
| `table1.csv` | destination country x survey year (166) | `cty_d`, `year`, `country_d`, `iso3_d`; log asylum applications over the survey year and the five preceding years (`log_05_applic`); the gravity instrument, log predicted weather-driven applications over the same years (`log_05_pmigr_ctrl_prc`); weather controls at the destination: temperature and precipitation and their squares, population-weighted, over the same six years (`tot_05_temp1_pop`, `tot_05_temp2_pop`, `tot_05_prec1_pop`, `tot_05_prec2_pop`) and in the survey year (`temp1_pop`, `temp2_pop`, `prec1_pop`, `prec2_pop`); subregion x year identifier for the regional trends (`fe_reg_trend`) | Table 1 |
| `table2.csv` | destination country x survey year (250) | as `table1.csv` | Table 2 |
| `table3.csv` | destination country x birth year x survey year (2,201) | `cty_d`, `birthyear`, `year`, `country_d` (cluster variable); log applications and log instrument cumulated over the years in which the cohort was aged 16-24 (`lapplications_exp_16_24_p`, `lpmigr_ctrl_prc_exp_16_24_p`); temperature and precipitation over the same years (`avg_temp1_pop_exp_16_24_p`, `avg_prec1_pop_exp_16_24_p`); survey-year weather controls and `fe_reg_trend` as in `table1.csv` | Table 3 |
| `fig1.csv` | origin x destination x year, 2000-2019 (28,064) | `origins` (`sample` = the non-OECD origins of the analysis, `oecd` = OECD origins, used in panel c only), `iso3_o`, `iso3_d`, `year`, asylum applications | Fig. 1 |
| `fig2a.csv` | destination country x survey year (166) | as `table1.csv`, without `log_05_applic` | Fig. 2a |
| `fig2b.csv` | destination country x survey year (329) | `cty_d`, `year`, `country_d`, `iso3_d`; shift-share exposure (`shiftshare`: 2000-2004 bilateral application shares times harmful-temperature days at each origin, summed over the survey year and the five preceding years) and its standardised value (`shiftshare_z`, mean 0 and standard deviation 1 over the national respondents of all Eurobarometer waves in these country-years); weather controls and `fe_reg_trend` as in `table1.csv` | Fig. 2b |
| `fig3.csv` | destination country x survey year (166) | as `table1.csv` | Fig. 3 |
| `edfig2.csv` | panel `a`: destination x year, 2015-2019 (140); panel `b`: origin x destination x year, 2015-2019 (7,172) | `panel`, `o`, `d`, `year`; predicted weather-driven applications summed over the year and the five preceding years (`W`, summed over origins in panel a); panel a: refugee-theme articles in the destination's media, all and with a climate theme (`n_ref`, `n_ref_climhaz`); panel b: migration articles that mention the origin and carry a climate theme (`n_mig_climhaz`) | Extended Data Fig. 2 |
| `edfig3.csv` | origin x destination x year, 2015-2019 (7,172) | `o`, `d`, `year`, `W`; current-year growing-season temperature and precipitation at the origin (`temp`, `prec`); articles in the destination's media that mention the origin: all, migration, all with a climate theme, migration with a climate theme (`n_all`, `n_mig`, `n_all_climhaz`, `n_mig_climhaz`) | Extended Data Fig. 3 |

Extended Data Fig. 1 has no dataset: the EIB Climate Survey comes without a licence that allows redistribution.

The tables and Figs. 2 and 3 also need the Eurobarometer respondent variables (outcomes, sex, age, education, employment, left-right self-placement, nationality), which cannot be redistributed. `code/eurobarometer.do` builds them from the 14 GESIS files listed below into `data/eurobarometer.dta`, and the scripts merge that file with the exhibit dataset on `country_d` and `year` (Table 3: `country_d`, `birthyear`, `year`).

The media counts come from two files that are also included:

| File | Content |
|---|---|
| `media_dest_year.csv` | Articles published by media in each EU28 country, by year (2015-2019): all articles, articles on migration and articles on refugees, each with counts by theme (climate change, weather hazards, conflict, persecution, economy, terrorism, crime, smuggling, borders) |
| `media_bilateral_dot.csv` | The same counts by destination media country, country mentioned (FIPS 10-4 code) and year |

Both files are built from the GDELT Global Knowledge Graph 2.1 (https://www.gdeltproject.org; free for unrestricted use with citation) by `code/gdelt/01_extract_gkg.py` and `code/gdelt/02_aggregate.py`. The extraction needs the GDELT master file lists and the domain-by-country list in `data/gdelt/ref/` (`masterfilelist.txt` and `masterfilelist-translation.txt` from http://data.gdeltproject.org/gdeltv2/, and `MASTER-GDELTDOMAINSBYCOUNTRY-MAY2018.TXT` from GDELT).

## Not included

These files contain or are built from data whose licences do not allow redistribution. `code/build_datasets.R` reads them to write the exhibit datasets above; the exhibit scripts read only `eurobarometer.dta` and the EIB file.

| File | Content | Used by |
|---|---|---|
| `gesis/ZA*.dta` | The 14 Eurobarometer files from GESIS (see Sources), under their GESIS file names | `eurobarometer.do` |
| `eurobarometer.dta` | Eurobarometer respondents in EU27 + UK, 2008-2019: outcomes, sex, age, birth year, education, employment, left-right self-placement and nationality; written by `code/eurobarometer.do` | Tables 1-3; Figs. 2, 3 |
| `migration_values_era5.dta` | The same respondents with asylum applications to the respondent's country over the survey year and the five preceding years, the gravity instrument and the weather controls | `build_datasets.R` (Tables 1, 2; Figs. 2, 3) |
| `migration_exposure_era5.dta` | The same respondents with applications and the instrument cumulated over the years in which the respondent was aged 16-24 | `build_datasets.R` (Table 3) |
| `gravity1_era5.dta`, `gravity2_era5.dta` | Origin-destination-year panel of asylum applications, predicted weather-driven applications, origin weather and bilateral migration-cost variables (distance, common language, contiguity, colonial ties) | `build_datasets.R` (Fig. 2b; Extended Data Figs. 2, 3) |
| `unhcr_gravity.dta` | Asylum applications by origin, destination and year, with OECD membership of the origin | `build_datasets.R` (Fig. 1) |
| `unhcr_asylum.dta` | Asylum applications to European destinations by origin and year, with OECD membership of the origin | `build_datasets.R` (Fig. 1) |
| `eib_climate_survey_2019.dta` | EIB Climate Survey 2019, respondent-level answers to question 9 with survey weights | Extended Data Fig. 1 |

Sources (the data keep the licences of their providers, given below):

- **Eurobarometer** (European Commission), distributed by the GESIS Data Archive (https://search.gesis.org). The GESIS terms of use do not allow redistribution; the files are free to download for research after registration. Download the Stata version of each study below and save it in `data/gesis/` under its GESIS name (for example `data/gesis/ZA4744_v5-0-0.dta`); if GESIS has since released a newer version, change the file name in `code/eurobarometer.do`.

  | Wave | Year | Study | Version | DOI | Outcomes |
  |---|---|---|---|---|---|
  | 69.2 | 2008 | ZA4744 | 5.0.0 | 10.4232/1.11755 | campaign theme, world problem, seriousness |
  | 70.1 | 2008 | ZA4819 | 3.0.2 | 10.4232/1.10989 | campaign theme, priority |
  | 71.1 | 2009 | ZA4971 | 4.0.0 | 10.4232/1.11756 | campaign theme, priority, world problem, seriousness |
  | 75.4 | 2011 | ZA5564 | 3.0.1 | 10.4232/1.11851 | world problem, seriousness |
  | 77.4 | 2012 | ZA5613 | 3.0.0 | 10.4232/1.12049 | priority |
  | 78.2 | 2012 | ZA5686 | 3.0.0 | 10.4232/1.12367 | priority |
  | 79.5 | 2013 | ZA5875 | 2.1.0 | 10.4232/1.12923 | priority |
  | 80.2 | 2013 | ZA5877 | 2.0.0 | 10.4232/1.12792 | world problem, seriousness |
  | 82.4 | 2014 | ZA5933 | 6.0.0 | 10.4232/1.13044 | priority |
  | 83.4 | 2015 | ZA6595 | 3.0.0 | 10.4232/1.13146 | world problem, seriousness |
  | 87.1 | 2017 | ZA6861 | 1.2.0 | 10.4232/1.12922 | world problem, seriousness |
  | 89.2 | 2018 | ZA7482 | 1.0.0 | 10.4232/1.13265 | campaign theme |
  | 90.1 | 2018 | ZA7484 | 1.0.0 | 10.4232/1.13211 | campaign theme, priority |
  | 91.3 | 2019 | ZA7572 | 1.0.0 | 10.4232/1.13372 | world problem, seriousness |

- **Asylum applications**: UNHCR Refugee Data Finder, asylum applications by country of origin and country of asylum (https://www.unhcr.org/refugee-statistics/download/, accessed 11 January 2021), CC BY 4.0.
- **Weather**: ERA5 hourly data on single levels from 1940 to present, Copernicus Climate Change Service (C3S) Climate Data Store (https://doi.org/10.24381/cds.adbb2d47), downloaded in 2023 under the Licence to use Copernicus Products. Contains modified Copernicus Climate Change Service information 2023. Neither the European Commission nor ECMWF is responsible for any use that may be made of the Copernicus information or data it contains.
- **Bilateral migration costs** (distance, common official language, contiguity, colonial ties): CEPII Gravity database, version V202010 (October 2020), https://www.cepii.fr/CEPII/en/bdd_modele/bdd_modele_item.asp?id=8, Etalab Open Licence 2.0 (Head and Mayer 2014, "Gravity Equations: Workhorse, Toolkit, and Cookbook", in Gopinath, Helpman and Rogoff (eds.), Handbook of International Economics, vol. 4, Elsevier, pp. 131-195).
- **News coverage**: The GDELT Project, Global Knowledge Graph 2.1, February 2015 to December 2019 (https://www.gdeltproject.org/), free for unrestricted use and redistribution with a citation to the GDELT Project and a link to its website (Leetaru and Schrodt 2013, "GDELT: Global Data on Events, Location, and Tone, 1979–2012", paper presented at the International Studies Association Annual Convention, San Francisco, April 2013). The two media files in this folder are counts aggregated from it; no article text or URLs are included.
- **EIB Climate Survey 2019–2020** (European Investment Bank, conducted by BVA): respondent-level data downloaded from https://www.eib.org/en/surveys/climate-survey/all-resources.

Respondent-level left-right self-placement (`lr10`, 1-10) is taken from the same Eurobarometer files.
