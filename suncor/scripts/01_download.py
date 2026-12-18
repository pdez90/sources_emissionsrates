"""Download Suncor Commerce City fenceline (HB21-1189) open-path data from the public API behind
https://suncor.data.spectrumenvsoln.com/data and keep the 5-min 'Filtered' values.
Out: raw/<path>/<YYYY-MM-DD>.csv.gz with columns t_unix,instrument,compound,value,flags (one row per value).
Usage: python3 -I 01_download.py OUTDIR START END   (dates YYYY-MM-DD, MST days)"""
import sys, os, json, gzip, time, urllib.request, datetime as dt
from concurrent.futures import ThreadPoolExecutor
OUT, START, END = sys.argv[1], sys.argv[2], sys.argv[3]
PATHS = ["A1","A2","B1","B2","C1","C2","D1","D2","E1","E2","Met1"]
API = "https://api.fenceline.info/v2/public?sdate={s}&edate={e}&pathway={p}&customerid=suncor"
def fetch(url, tries=4):
    for k in range(tries):
        try:
            req = urllib.request.Request(url, headers={"Accept-Encoding": "gzip", "User-Agent": "research-download (academic air-quality study)"})
            with urllib.request.urlopen(req, timeout=120) as r:
                b = r.read()
                if r.headers.get("Content-Encoding") == "gzip" or b[:2] == b"\x1f\x8b": b = gzip.decompress(b)
                return json.loads(b)
        except Exception as ex:
            time.sleep(2 * (k + 1)); err = ex
    raise err
def rows(j):
    out = []
    def walk(x):
        if isinstance(x, list):
            for v in x: walk(v)
        elif isinstance(x, dict):
            if "times" in x and "display-data" in x:
                inst = x.get("instrument", "")
                for t, d in zip(x["times"], x["display-data"]):
                    f = (d or {}).get("300", {}).get("Filtered", {})
                    for comp, v in f.items():
                        out.append((t, inst, comp, v.get("value", ""), "|".join(v.get("flags", []))))
            else:
                for v in x.values(): walk(v)
    walk(j); return out
def job(p, day):
    fn = os.path.join(OUT, p, day.isoformat() + ".csv.gz")
    if os.path.exists(fn): return 0
    s = int(dt.datetime(day.year, day.month, day.day, 7, tzinfo=dt.timezone.utc).timestamp())  # 00:00 MST
    R = rows(fetch(API.format(s=s, e=s + 86400, p=p)))
    os.makedirs(os.path.dirname(fn), exist_ok=True)
    with gzip.open(fn + ".tmp", "wt") as g:
        g.write("t_unix,instrument,compound,value,flags\n")
        for r in R: g.write('%d,%s,"%s",%s,%s\n' % r)
    os.replace(fn + ".tmp", fn); return len(R)
d0, d1 = dt.date.fromisoformat(START), dt.date.fromisoformat(END)
days = [d0 + dt.timedelta(n) for n in range((d1 - d0).days + 1)]
tasks = [(p, d) for d in days for p in PATHS]
t0 = time.time(); done = 0; fails = []
with ThreadPoolExecutor(6) as ex:
    futs = {ex.submit(job, p, d): (p, d) for p, d in tasks}
    for f in futs:
        try: f.result()
        except Exception as e: fails.append((futs[f], str(e)))
        done += 1
        if done % 500 == 0: print(done, "/", len(tasks), round(time.time() - t0), "s", flush=True)
print("done", done, "fails", len(fails)); [print(x) for x in fails[:50]]
