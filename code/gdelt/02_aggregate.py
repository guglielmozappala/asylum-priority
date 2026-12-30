#!/usr/bin/env python3
##################################################################################

# This script sums the daily counts written by code/gdelt/01_extract_gkg.py to
# destination x year (data/media_dest_year.csv) and to destination x country
# mentioned x year (data/media_bilateral_dot.csv). Counts are numbers of
# articles: all articles (n_all), migration articles (n_mig) and refugee-theme
# articles (n_ref), each also by theme (for example n_mig_climhaz).

# Run from the repository root: python3 code/gdelt/02_aggregate.py

##################################################################################

##################################################################################
# Set up
##################################################################################

import glob, os
import pandas as pd

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
D = os.path.join(DATA, "gdelt")
FR = ["clim", "wxhaz", "climhaz", "conf", "persec", "econ", "terror", "crime", "smuggle", "border"]
V = [f"n_{g}" + s for g in ("all", "mig", "ref") for s in [""] + [f"_{f}" for f in FR]]
cols = ["day", "dest", "origin"] + V
parts = []
for f in sorted(glob.glob(os.path.join(D, "agg", "*.tsv.gz"))):
    a = pd.read_csv(f, sep="\t", header=None, names=cols, dtype={"day": str, "dest": str, "origin": str},
                    keep_default_na=False)
    a["year"] = a.day.str[:4].astype(int)
    parts.append(a.groupby(["dest", "origin", "year"])[V].sum().reset_index())
    print(os.path.basename(f), len(a), flush=True)
x = pd.concat(parts).groupby(["dest", "origin", "year"])[V].sum().reset_index()
dy = x[x.origin == "__"].drop(columns="origin")
bil = x[x.origin != "__"].merge(dy[["dest", "year", "n_all"]].rename(columns={"n_all": "n_all_d"}), on=["dest", "year"])
dy.to_csv(os.path.join(DATA, "media_dest_year.csv"), index=False)
bil.to_csv(os.path.join(DATA, "media_bilateral_dot.csv"), index=False)
print("dest-years", len(dy), "| dest x origin x year", len(bil))
