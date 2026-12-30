# Replication code for "Weather shocks in asylum origin countries raise the political priority of climate change"

Guglielmo Zappalà, Bocconi University.

This repository contains the code that produces every table and figure of the main text and the Extended Data.

## Structure

```
code/      the Eurobarometer cleaning script, one script per exhibit, a shared helper and the GDELT extraction
data/      input data; see data/README.md for sources, licences and what is not included
results/   tables/ and figures/, written by the scripts
```

## Data availability

The Eurobarometer survey data used to estimate the regressions in Tables 1-3 and Figs. 2 and 3 cannot be redistributed. All tables and figures are stored in `results/`, but these results cannot be reproduced without first downloading the Eurobarometer files from the GESIS Data Archive, which are free for research after registration (the 14 files are listed in `data/README.md`). The EIB Climate Survey used in Extended Data Fig. 1 cannot be redistributed either (see `data/README.md`). All other data are included in `data/`, so Fig. 1 and Extended Data Figs. 2 and 3 can be reproduced directly from this repository.

## Exhibits and scripts

| Exhibit | Script | Output |
|---|---|---|
| Table 1 | `code/table1_baseline.do` | `results/tables/table1_baseline.tex` |
| Table 2 | `code/table2_other_outcomes.do` | `results/tables/table2_other_outcomes.tex` |
| Table 3 | `code/table3_formative_exposure.do` | `results/tables/table3_formative_exposure.tex` |
| Fig. 1 | `code/fig1_asylum_map.R` | `results/figures/fig1_asylum_map.pdf` |
| Fig. 2 | `code/fig2_reduced_form.R` | `results/figures/fig2a_reduced_form.pdf`, `fig2b_shiftshare.pdf` |
| Fig. 3 | `code/fig3_heterogeneity.do` | `results/figures/fig3a_political_orientation.pdf`, `fig3b_education.pdf` |
| Extended Data Fig. 1 | `code/edfig1_eib_survey.R` | `results/figures/edfig1_eib_survey.pdf` |
| Extended Data Fig. 2 | `code/edfig2_media_climate.R` | `results/figures/edfig2_media_climate.pdf` |
| Extended Data Fig. 3 | `code/edfig3_media_channels.R` | `results/figures/edfig3_media_channels.pdf` |

Each script reads the dataset named after its exhibit in `data/` (for example `data/table1.csv`); `code/build_datasets.R` writes these datasets from the full analysis files, which are not included. The tables and Figs. 2 and 3 merge the exhibit dataset with the Eurobarometer respondent file `data/eurobarometer.dta`, which `code/eurobarometer.do` builds from the GESIS files. `code/media_data.R` holds the regression and figure helpers shared by Extended Data Figs. 2 and 3. `code/fig3_heterogeneity.do` also prints to its log the p-values of the left-right differences from the fully interacted 2SLS model reported in the text.

The media counts in `data/` are produced from the GDELT Global Knowledge Graph by `code/gdelt/01_extract_gkg.py` (streams the raw GKG files, about 15 hours of run time) and `code/gdelt/02_aggregate.py`. The aggregated output is included, so these two steps can be skipped.

## Running the code

The Eurobarometer microdata cannot be redistributed. Download the 14 GESIS files listed in `data/README.md` into `data/gesis/` and build the respondent file first, from the repository root:

```
stata-se -b do code/eurobarometer.do
```

Then run each exhibit script from the repository root, in any order:

```
stata-se -b do code/table1_baseline.do
Rscript code/fig1_asylum_map.R
```

Fig. 1, Extended Data Figs. 2 and 3 do not need the Eurobarometer file; Extended Data Fig. 1 needs the EIB file (see `data/README.md`).

## Software

- Stata 19 with `reghdfe`, `ivreghdfe`, `ftools`, `ivreg2`, `ranktest`, `estout` and `coefplot` (all from SSC).
- R 4.6.1 with `data.table`, `dplyr`, `fixest`, `haven`, `ggplot2`, `ggtext`, `patchwork`, `cowplot`, `scales`, `sf`, `rnaturalearth`, `rnaturalearthdata` and `countrycode`.
- Python 3 with `pandas` (GDELT extraction only).
