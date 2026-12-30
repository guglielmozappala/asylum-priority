#!/usr/bin/env python3
##################################################################################

# This script reads every GDELT Global Knowledge Graph file (English and
# translingual) from 19 February 2015 to 31 December 2019, keeps the web
# articles published by outlets in the EU28, and writes daily counts of articles
# by destination, country mentioned and theme to data/gdelt/agg/. No raw GDELT
# file is stored. The run takes about 15 hours and can be resumed.

# Run from the repository root: python3 code/gdelt/01_extract_gkg.py data/gdelt

# Themes, outlets and sample filters are defined in code/gdelt/gkg_defs.py.

##################################################################################

##################################################################################
# Set up
##################################################################################

import argparse, collections, csv, gzip, io, os, re, sys, time, urllib.error, urllib.request, zipfile
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gkg_defs as gd
from gkg_defs import FRAMES_RE, STORE_RE, OUTAGE, EXCLUDE_DOMAINS, MIGRATION, MIGRATION_BROAD, REFUGEE

csv.field_size_limit(sys.maxsize)
REF, MIG_BROAD, MIG_STRICT = REFUGEE, MIGRATION_BROAD, MIGRATION
FR = ["clim", "wxhaz", "climhaz", "conf", "persec", "econ", "terror", "crime", "smuggle", "border"]
GROUPS = ["all", "mig", "ref"]
NV = len(GROUPS) * (1 + len(FR))
_memo = {}

def frames_of_set(themes):
    out = set()
    for t in themes:
        f = _memo.get(t)
        if f is None:
            f = _memo[t] = frozenset(k for k, rx in FRAMES_RE.items() if rx.search(t))
        out |= f
    if "clim" in out or "wxhaz" in out:
        out = out | {"climhaz"}
    return out

def keep_theme(t):
    return any(rx.search(t) for rx in STORE_RE)

def fetch(url, tries=4, net_wait=3 * 3600):
    url = url.replace("http://", "https://")
    k, t0 = 0, time.time()
    while True:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "research-client/1.0"})
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read()
        except urllib.error.HTTPError:
            k += 1
            if k >= tries:
                raise
            time.sleep(3 * k)
        except Exception:
            if time.time() - t0 > net_wait:
                raise
            time.sleep(min(60, 5 * (k + 1)))
            k += 1

def process(job):
    day, ts, url = job
    try:
        raw = fetch(url)
        zf = zipfile.ZipFile(io.BytesIO(raw))
        data = zf.read(zf.namelist()[0]).decode("utf-8", errors="replace")
    except Exception as e:
        return (day, ts, [], {}, {}, 0, 0, f"{type(e).__name__}: {e}")
    rows, agg = [], collections.defaultdict(lambda: [0] * NV)
    dom = collections.defaultdict(lambda: [0] * 6)
    n_rec = n_eu = 0
    for line in data.split("\n"):
        if not line:
            continue
        p = line.split("\t")
        if len(p) < 16:
            continue
        n_rec += 1
        if p[2] != "1":
            continue
        dest, msrc = gd.dest_of(p[3])
        if dest is None:
            continue
        n_eu += 1
        domain = p[3].lower().removeprefix("www.")
        # theme mentions with counts and first offset (GKG enhanced themes field), fallback the plain themes field
        cnt, first = collections.Counter(), {}
        if len(p) > 8 and p[8]:
            for item in p[8].split(";"):
                if not item:
                    continue
                th, _, off = item.rpartition(",")
                if not th:
                    th, off = item, ""
                cnt[th] += 1
                if off.isdigit():
                    o = int(off)
                    if th not in first or o < first[th]:
                        first[th] = o
        if not cnt and p[7]:
            for th in p[7].split(";"):
                if th:
                    cnt[th.split(",")[0]] += 1
        themes = set(cnt)
        fr = frames_of_set(themes)
        is_mig = any(MIG_BROAD.search(t) for t in themes)
        is_strict = any(MIG_STRICT.search(t) for t in themes)
        is_ref = any(REF.search(t) for t in themes)
        d = dom[(dest, domain)]
        d[0] += 1; d[1] += is_strict; d[2] += is_strict and ("clim" in fr); d[3] += is_strict and ("climhaz" in fr)
        d[4] += is_ref
        excluded = domain in EXCLUDE_DOMAINS
        d[5] = int(excluded)
        if excluded:
            continue
        ctys = set()
        if p[9]:
            for loc in p[9].split(";"):
                q = loc.split("#")
                if len(q) > 2 and q[2]:
                    ctys.add(q[2])
        vec = [0] * NV
        for gi, flag in enumerate((True, is_strict, is_ref)):
            if not flag:
                continue
            base = gi * (1 + len(FR))
            vec[base] = 1
            for fi, f in enumerate(FR):
                if f in fr:
                    vec[base + 1 + fi] = 1
        for o in ctys | {"__"}:
            a = agg[(dest, o)]
            for i, v in enumerate(vec):
                if v:
                    a[i] += v
        if is_mig:
            lang = "eng"
            if len(p) > 25 and p[25]:
                m = re.search(r"srclc:(\w+)", p[25]); lang = m.group(1) if m else ""
            tone = p[15].split(",") if p[15] else []
            wc = tone[6] if len(tone) > 6 else ""
            th = ";".join(f"{t}:{cnt[t]}:{first.get(t, '')}" for t in sorted(themes) if keep_theme(t))
            url = p[4].replace("\t", " ")
            rows.append([day, ts, dest, p[3], msrc, lang, tone[0] if tone else "", wc, int(is_strict), int(is_ref),
                         ",".join(sorted(fr)), th, ";".join(sorted(ctys)), url])
    return (day, ts, rows, dict(agg), dict(dom), n_rec, n_eu, "")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("outdir")
    ap.add_argument("--start", default="20150219")
    ap.add_argument("--end", default="20191231")
    ap.add_argument("--workers", type=int, default=12)
    ap.add_argument("--every", type=int, default=1)
    a = ap.parse_args()
    out = os.path.expanduser(a.outdir)
    for sub in ("mig", "agg", "domain"):
        os.makedirs(os.path.join(out, sub), exist_ok=True)
    with open(os.path.join(out, "README.txt"), "w") as f:
        f.write(__doc__)
        f.write("\nagg columns: day dest origin " + " ".join(f"n_{g}" + "".join(f" n_{g}_{x}" for x in FR) for g in GROUPS) + "\n")
    donef = os.path.join(out, "done_days.txt")
    done = set(open(donef).read().split()) if os.path.exists(donef) else set()
    jobs = [j for j in gd.file_list(a.start, a.end, a.every) if j[0] not in done and j[0] not in OUTAGE]
    expect = collections.Counter(j[0] for j in jobs)
    print(f"{len(jobs)} files over {len(expect)} days to process ({len(done)} days already done; outage days skipped)", flush=True)
    buf_rows = collections.defaultdict(list)
    buf_agg = collections.defaultdict(lambda: collections.defaultdict(lambda: [0] * NV))
    buf_dom = collections.defaultdict(lambda: collections.defaultdict(lambda: [0] * 6))
    got, netbad = collections.Counter(), collections.Counter()
    stats = collections.defaultdict(lambda: [0, 0, 0])
    errlog = open(os.path.join(out, "errors.log"), "a")
    daylog = open(os.path.join(out, "day_stats.tsv"), "a")
    t0, nf = time.time(), 0

    def flush(day):
        ym = day[:6]
        if netbad[day]:
            buf_rows.pop(day, None); buf_agg.pop(day, None); buf_dom.pop(day, None); stats.pop(day, None)
            errlog.write(f"{day}\tDAY SKIPPED: {netbad[day]} files failed on network errors, rerun to fill\n"); errlog.flush()
            print(f"day {day} skipped ({netbad[day]} network failures); rerun the script to fill it", flush=True)
            return
        with gzip.open(os.path.join(out, "mig", f"{ym}.tsv.gz"), "at", encoding="utf-8") as f:
            csv.writer(f, delimiter="\t", lineterminator="\n").writerows(buf_rows.pop(day, []))
        with gzip.open(os.path.join(out, "agg", f"{ym}.tsv.gz"), "at", encoding="utf-8") as f:
            for (d, o), v in sorted(buf_agg.pop(day, {}).items()):
                f.write("\t".join([day, d, o] + [str(x) for x in v]) + "\n")
        with gzip.open(os.path.join(out, "domain", f"{ym}.tsv.gz"), "at", encoding="utf-8") as f:
            for (d, dm), v in sorted(buf_dom.pop(day, {}).items()):
                f.write("\t".join([day, d, dm] + [str(x) for x in v]) + "\n")
        s = stats.pop(day)
        daylog.write(f"{day}\t{expect[day]}\t{s[0]}\t{s[1]}\t{s[2]}\n"); daylog.flush()
        with open(donef, "a") as f:
            f.write(day + "\n")

    with Pool(a.workers, initializer=gd.init) as pool:
        for day, ts, rows, agg, dom, n_rec, n_eu, err in pool.imap_unordered(process, jobs, chunksize=1):
            nf += 1; got[day] += 1
            st = stats[day]; st[0] += n_rec; st[1] += n_eu
            if err:
                st[2] += 1
                if not err.startswith("HTTPError"):
                    netbad[day] += 1
                errlog.write(f"{ts}\t{err}\n"); errlog.flush()
            buf_rows[day].extend(rows)
            B = buf_agg[day]
            for k, v in agg.items():
                b = B[k]
                for i, x in enumerate(v):
                    if x:
                        b[i] += x
            Dm = buf_dom[day]
            for k, v in dom.items():
                b = Dm[k]
                for i in range(5):
                    b[i] += v[i]
                b[5] = v[5]
            if got[day] == expect[day]:
                flush(day)
            if nf % 200 == 0:
                el = time.time() - t0
                print(f"{nf}/{len(jobs)} files, {el/3600:.2f} h, {nf/el:.2f} files/s, "
                      f"eta {(len(jobs)-nf)/(nf/el)/3600:.1f} h", flush=True)
    print(f"finished {nf} files in {(time.time()-t0)/3600:.2f} h", flush=True)

if __name__ == "__main__":
    main()
