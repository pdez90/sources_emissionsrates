# Annotated NAIP image of the south fence with the Method 325 samplers marked by mean benzene (ug/m3).
# NAIP from the USGS National Map image service (public domain); sampler coordinates and means from 07/08 outputs.
import csv, math, os, urllib.request, io, sys
from PIL import Image, ImageDraw, ImageFont
BASE = os.environ.get("SUNCOR_BASE", os.path.join(os.getcwd(), "suncor"))
lat0, lon0, h = 39.8000, -104.9470, 420          # centre and half-width (m)
dla = h/110540; dlo = h/(111320*math.cos(math.radians(39.8))); N = 1600
bb = f"{lon0-dlo},{lat0-dla},{lon0+dlo},{lat0+dla}"
url = ("https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPImagery/ImageServer/exportImage?"
       f"bbox={bb}&bboxSR=4326&imageSR=4326&size={N},{N}&format=jpg&f=image")
im = Image.open(io.BytesIO(urllib.request.urlopen(url, timeout=120).read())).convert("RGB")
im.save(f"{BASE}/raw/naip/south_fence_wide.jpg")
loc = {}; mean = {}
for r in csv.DictReader(open(f"{BASE}/results/method325_benzene_samples.csv")):
    if r["SamplerType"] == "Regular Monitor" and r["lat"] and r["benz"]:
        loc[r["SamplerName"]] = (float(r["lat"]), float(r["lon"])); mean.setdefault(r["SamplerName"], []).append(float(r["benz"]))
mean = {k: sum(v)/len(v) for k, v in mean.items()}
d = ImageDraw.Draw(im)
try: f = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 30)
except Exception: f = ImageFont.load_default()
for s, (la, lo) in loc.items():
    x = (lo - (lon0 - dlo))/(2*dlo)*N; y = ((lat0 + dla) - la)/(2*dla)*N
    if not (0 <= x < N and 0 <= y < N): continue
    hi = mean[s] > 2.2; c = (230, 30, 30) if hi else (30, 120, 255); r = 16
    d.ellipse([x-r, y-r, x+r, y+r], outline=c, width=6)
    t = f"{s} {mean[s]:.1f}"; d.rectangle([x+20, y-18, x+20+d.textlength(t, font=f)+8, y+18], fill=(255, 255, 255))
    d.text((x+24, y-16), t, fill=c, font=f)
d.rectangle([10, N-60, 900, N-10], fill=(255, 255, 255))
d.text((20, N-52), "Method 325 benzene, mean 2022-2025 (ug/m3). Red: high south-fence samplers. NAIP imagery (USGS)", fill=(0, 0, 0), font=ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 24) if hasattr(f, "path") else f)
im.save(f"{BASE}/results/method325_south_fence_naip.png"); print("ok", len(loc))
