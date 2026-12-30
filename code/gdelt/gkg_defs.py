##################################################################################

# This script defines the destination countries, the GDELT files to process, the
# themes and the sample filters used by code/gdelt/01_extract_gkg.py.

# Reference files are read from data/gdelt/ref/ (see data/README.md), or from
# the folder set in the environment variable GDELT_REF.

##################################################################################

##################################################################################
# Set up
##################################################################################

import collections, os, re

REF = os.environ.get("GDELT_REF", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "gdelt", "ref"))

EU28 = {"AU","BE","BU","HR","CY","EZ","DA","EN","FI","FR","GM","GR","HU","EI","IT",
        "LG","LH","LU","MT","NL","PL","PO","RO","LO","SI","SP","SW","UK"}
TLD = {"at":"AU","be":"BE","bg":"BU","hr":"HR","cy":"CY","cz":"EZ","dk":"DA","ee":"EN",
       "fi":"FI","fr":"FR","de":"GM","gr":"GR","hu":"HU","ie":"EI","it":"IT","lv":"LG",
       "lt":"LH","lu":"LU","mt":"MT","nl":"NL","pl":"PL","pt":"PO","ro":"RO","sk":"LO",
       "si":"SI","es":"SP","se":"SW","uk":"UK"}

##################################################################################
# Migration articles
##################################################################################
# MIGRATION = strict migration theme: an article is a migration article if any of its GKG themes matches.
# MIGRATION_BROAD = wider net, used only to decide which articles are written to the per-article files (mig/).
# REFUGEE = refugee and asylum themes (a subset of MIGRATION).
MIGRATION = re.compile(r"^REFUGEES$|^IMMIGRATION$|^WB_2837_IMMIGRATION$|^TAX_FNCACT_IMMIGRANTS?$|^TAX_FNCACT_REFUGEES?$|"
                       r"ASYLUM|^SOC_REFUGEECAMP$|^WB_2665_REFUGEE_RESETTLEMENT$")
MIGRATION_BROAD = re.compile(r"REFUGEE|IMMIGRA|ASYLUM|MIGRANT|DISPLACED|WB_2836_MIGRATION|EPU_CATS_MIGRATION_FEAR_MIGRATION|"
                             r"EMIGRATION")
REFUGEE = re.compile(r"^REFUGEES$|^TAX_FNCACT_REFUGEES?$|ASYLUM|^SOC_REFUGEECAMP$|^WB_2665_REFUGEE_RESETTLEMENT$")

##################################################################################
# Frames: GKG themes an article carries
##################################################################################
# climhaz (climate theme in the figures) = clim or wxhaz. Weather hazards exclude tags that mostly refer to something
# else in migration news: NATURAL_DISASTER_ICE / ICY (US Immigration and Customs Enforcement), DROWN* (sea
# crossings), cold exposure en route (HYPOTHERMIA, FROSTBITE, SNOW, ...), geophysical hazards, SMOG, and broad World
# Bank agriculture and crop tags.
FRAMES = {
    "clim": r"CLIMATE_CHANGE|ENV_CLIMATECHANGE|GLOBAL_WARMING|WB_571_CLIMATE_SCIENCE",
    "wxhaz": (r"^NATURAL_DISASTER_(DROUGHTS?|FLOOD\w*|HEAVY_RAINS?|TORRENTIAL_RAIN\w*|INTENSE_RAINFALL|"
              r"MONSOON\w*|HURRICANES?|CYCLONES?|TYPHOONS?|TROPICAL_STORM|TORNADO\w*|TWISTER|\w*STORM|"
              r"STRONG_WINDS|HIGH_WIND|HEAVY_WINDS|SUSTAINED_WINDS|WINDSTORM|HEAT_?WAVES?|EXTREME_WEATHER|"
              r"SEVERE_WEATHER|WILDFIRES?|FOREST_FIRES?|BRUSH_FIRE|LANDSLIDES?|MUDSLIDES?|FAMINE|"
              r"DESERTIFICATION|LOCUSTS?|HIGH_WATER|WATER_LEVEL|NATURAL_DISASTERS?)$"
              r"|^FOOD_SECURITY$|^WB_199_FOOD_SECURITY$|^DROUGHT$|^FAMINE$"),
    "conf": (r"^ARMEDCONFLICT$|^WB_2433_CONFLICT_AND_VIOLENCE$|^UNREST_BELLIGERENT$|^REBELLION$|^REBELS$|"
             r"^WB_2451_REBELS_GUERRILLAS_AND_INSURGENTS$|^WB_739_POLITICAL_VIOLENCE_AND_CIVIL_WAR$|"
             r"INSURGEN|CIVIL_WAR"),
    "persec": r"PERSECUTION|HUMAN_RIGHTS_ABUSES|TORTURE|UNREST_CRACKDOWN|REPRESSION",
    "econ": (r"POVERTY|UNEMPLOY|^WB_2131_EMPLOYABILITY_SKILLS_AND_JOBS$|^ECON_COST_OF_LIVING$|"
             r"^ECON_WORKINGCLASS$|MIGRANT_WORKERS"),
    "terror": r"^TERROR",
    "crime": r"^SOC_GENERALCRIME$|^UNGP_CRIME_VIOLENCE$|ORGANIZED_CRIME|^CRIME_",
    "smuggle": r"SMUGGL|TRAFFICK",
    "border": r"^BORDER$|^WB_2491_BORDER_SECURITY$|^UNREST_CLOSINGBORDER$",
}
FRAMES_RE = {k: re.compile(v) for k, v in FRAMES.items()}

# Wider theme patterns, used only to decide which themes are written to the per-article files (mig/).
STORE_RE = [re.compile(v) for v in (
    r"REFUGEE|IMMIGRA|ASYLUM|MIGRANT|DISPLACED|WB_2836_MIGRATION|EPU_CATS_MIGRATION_FEAR_MIGRATION|EMIGRATION",
    r"^REFUGEES$|^IMMIGRATION$|^WB_2837_IMMIGRATION$|^TAX_FNCACT_IMMIGRANTS?$|^TAX_FNCACT_REFUGEES?$|ASYLUM|^SOC_REFUGEECAMP$|^WB_2665_REFUGEE_RESETTLEMENT$",
    r"CLIMATE_CHANGE|ENV_CLIMATECHANGE|WB_568_CLIMATE|WB_571_CLIMATE|GLOBAL_WARMING",
    r"NATURAL_DISASTER|DROUGHT|FAMINE|DESERTIF|FOOD_SECURITY|WATER_SECURITY|CROP|HARVEST|HEATWAVE|HEAT_WAVE",
    r"ARMEDCONFLICT|WB_2433_CONFLICT_AND_VIOLENCE|WB_739_POLITICAL_VIOLENCE|UNREST_BELLIGERENT|MILITARY|REBEL|MILITANT|INSURGEN|CIVIL_WAR",
    r"PERSECUTION|HUMAN_RIGHTS_ABUSES|TORTURE|UNREST_CRACKDOWN|REPRESSION",
    r"POVERTY|UNEMPLOY|^ECON_|MIGRANT_WORKERS|JOBS",
    r"^TERROR",
    r"CRIME|BORDER|SMUGGL|TRAFFICK",
)] + list(FRAMES_RE.values())

##################################################################################
# Sample filters (applied article by article at extraction)
##################################################################################
# GDELT outage: fewer than 20% of the day's files published
OUTAGE = {"20151021", "20151022"}
# Aggregator outlets: in some year >= 300 migration articles and more than 30% of them tagged with climate change (EU
# rate about 2-3%); these pages carry the themes of sidebar content
EXCLUDE_DOMAINS = {"ziarelive.ro", "nieuwsbank.nl", "dolezite.sk", "monde-diplomatique.de", "pharmazeutische-zeitung.de"}


##################################################################################
# Destination of an outlet
##################################################################################
def load_domains():
    d = {}
    with open(os.path.join(REF, "MASTER-GDELTDOMAINSBYCOUNTRY-MAY2018.TXT"), encoding="utf-8", errors="replace") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) >= 2 and p[0] not in d:
                d[p[0].lower()] = p[1]
    return d

DOM = None
def init():
    global DOM
    DOM = load_domains()

def dest_of(domain):
    dm = domain.lower()
    if dm.startswith("www."):
        dm = dm[4:]
    c = DOM.get(dm)
    if c:
        return (c, "list") if c in EU28 else (None, None)
    tld = dm.rsplit(".", 1)[-1]
    if tld in TLD:
        return TLD[tld], "tld"
    return None, None


##################################################################################
# GKG files to process: English and translingual streams
##################################################################################
def file_list(start, end, every):
    jobs = []
    for fn in ("masterfilelist.txt", "masterfilelist-translation.txt"):
        with open(os.path.join(REF, fn)) as f:
            for line in f:
                p = line.split()
                if len(p) < 3 or not p[2].endswith("gkg.csv.zip"):
                    continue
                ts = p[2].rsplit("/", 1)[-1].split(".")[0]
                day = ts[:8]
                if start <= day <= end:
                    jobs.append((day, ts + ("T" if "translation" in p[2] else "E"), p[2]))
    jobs.sort()
    if every > 1:
        keep, cnt = [], collections.Counter()
        for j in jobs:
            k = (j[0], j[1][-1])
            if cnt[k] % every == 0:
                keep.append(j)
            cnt[k] += 1
        jobs = keep
    return jobs
