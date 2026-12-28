# Parse 2025 CCND sensor-triggered canister reports (text tables) -> processed/ccnd_canister_triggered.csv
# Columns: site, date, trigger time (local), compound, triggered value (ppbv, '<' = non-detect -> NA, flag kept)
import re, subprocess, glob, csv, sys, os
D = sys.argv[1]; OUT = sys.argv[2]
CMP = {"butane":"butane","isobutane":"isobutane","isopentane":"isopentane","n-pentane":"n-pentane","propane":"propane",
       "ethane":"ethane","benzene":"benzene","toluene":"toluene","ethylbenzene":"ethylbenzene","m,p-xylenes":"m,p-xylenes"}
rows = []
for f in sorted(glob.glob(os.path.join(D, "CCND Trigger_*.pdf"))):
    t = subprocess.run(["pdftotext", "-layout", f, "-"], capture_output=True, text=True).stdout
    m = re.search(r"Trigger_(CM\d+)_(\d{8})", f); site, ymd = m.group(1), m.group(2)
    tm = re.search(r"collection occurred at\s+(\d{1,2}:\d{2})\s*([ap])\.?m", t, re.I)
    hhmm = tm.group(1) + tm.group(2).lower() if tm else ""
    # Table 3 section: lines between 'Sensor-Triggered Event Sample' header and 'ppbv ='
    mm = re.search(r"\n\s*1,2,3-trimethylbenzene\s+526-73-8\s+[<0-9]", t, re.I); i = mm.start() if mm else len(t); j = t.find("ppbv = parts per billion", i)
    for line in t[i:j].splitlines():
        s = line.strip().lower()
        for k in CMP:
            if re.match(re.escape(k) + r"\s+\d", s):
                toks = re.split(r"\s{2,}", line.strip())
                val = toks[-1]; num = re.match(r"([<]?)([0-9.]+)", val)
                rows.append(dict(site=site, date=f"{ymd[:4]}-{ymd[4:6]}-{ymd[6:]}", trigger_time=hhmm, compound=CMP[k],
                                 ppb="" if (not num or num.group(1) == "<") else num.group(2), raw=val))
with open(OUT, "w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=["site","date","trigger_time","compound","ppb","raw"]); w.writeheader(); w.writerows(rows)
print(len(rows), "rows from", len({(r['site'], r['date']) for r in rows}), "reports")
