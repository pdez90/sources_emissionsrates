# Step 74: Hite CH4 against other measured wastewater plants and against the per-BOD emission factors; inventory status.
# Inputs (all committed):
#   data/reference/methane_hite_bottomup_inputs.csv  Hite flow (MGD), influent BOD (mg/L), IPCC and Moore et al. 2023 factors
#   data/reference/metro_bod_history.csv              Metro system flow and BOD5 load 2015-2024 (2024 ACFR); mg/L recomputed here
#   data/reference/hite_dmr_influent_bod.csv          Hite-only monthly influent BOD5 from EPA DMRs (step 09), as a check
#   data/reference/wwtp_methane_factors.csv           factors not already in the inputs file (Moore measured/inventory ratio, intensity range)
#   data/reference/wwtp_methane_benchmarks.csv        measured CH4 at other plants, with sources
#   results/methane/{methane_car_flux_summary, methane_hite_emission, methane_bottom_up}.csv  Hite estimates (steps 60, 71, 73)
# BOD: one parameter, HITE_BOD_MG_L. It defaults to the inputs file's bod_conc: 259 mg/L, Metro's 2024 system-wide load / flow
#   (Hite + Northern Treatment Plant; assumed the same at Hite). Set HITE_BOD_MG_L (or edit the inputs file) to override.
#   Sensitivity: the 2015-2024 range of the ACFR concentrations, and the Hite-only DMR means (2024; 2023-2025; Oct 2025, the car survey).
#   Unlike step 73 (whose central BOD load averages flow x concentration with population x per-capita), the load here is flow x concentration only.
# Outputs: results/methane/benchmark_table.csv, hite_intensity.csv, bod_sensitivity.csv, biogas_mass_balance.csv, biogas_leak_partition.csv, inventory_status.csv; results/paper_figs/fig6_wwtp_benchmark.{png,csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "methane"); FIG <- file.path(RESULTS, "paper_figs"); dir.create(FIG, showWarnings = FALSE, recursive = TRUE)
REF <- file.path(REPO, "data", "reference")
inp <- fread(file.path(REF, "methane_hite_bottomup_inputs.csv")); v <- function(n, col) inp[name == n][[col]]
fac <- fread(file.path(REF, "wwtp_methane_factors.csv")); bm <- fread(file.path(REF, "wwtp_methane_benchmarks.csv"))
M3_PER_MG <- 3785.41

# ---------------- Hite size ----------------
HITE_FLOW_MGD <- v("flow", "central")
HITE_BOD_MG_L <- as.numeric(envpath("HITE_BOD_MG_L", as.character(v("bod_conc", "central"))))   # influent BOD5, mg/L
bod_source <- if (nzchar(Sys.getenv("HITE_BOD_MG_L"))) "HITE_BOD_MG_L environment variable" else inp[name == "bod_conc"]$source
flow_m3d <- HITE_FLOW_MGD*M3_PER_MG
bod_t_d <- flow_m3d*HITE_BOD_MG_L/1e6                                                         # t BOD/day (= kg BOD/m3 x m3/d / 1000)
cat(sprintf("Hite: %.0f MGD = %.0f m3/d; influent BOD %.0f mg/L -> %.1f t BOD/day\n", HITE_FLOW_MGD, flow_m3d, HITE_BOD_MG_L, bod_t_d))

# ---------------- Hite estimates (kg CH4/h) ----------------
s71 <- fread(file.path(OUT, "methane_car_flux_summary.csv"))[variant == "split, Birch else CM8, min 0.8" & subset == "ethane-free"]
e60 <- fread(file.path(OUT, "methane_hite_emission.csv"))[tracer == "ch4"]
e60_keep <- e60[variant %in% c("HRRR wind, hotspots + WNW masked", "HRRR wind, masked, bins downwind of other CH4 sources dropped", "CCND wind, hotspots + WNW masked")]
e73 <- fread(file.path(OUT, "methane_bottom_up.csv"))
b73 <- function(pat) e73[grepl(pat, route, fixed = TRUE)]$central
H <- rbind(
  data.table(estimate = "Car transects, Oct 2025 (step 71)", id = "car", kgh = s71$Q_median, kgh_low = s71$Q_min, kgh_high = s71$Q_max,
             basis = "area split, Birch else CM8 wind, ethane-free; median and range of 3 transects"),
  data.table(estimate = "CDPHE mobile labs, 2023-2025 (step 60)", id = "cdphe", kgh = e60[1]$Q_tpy*1000/8760,
             kgh_low = min(e60_keep$Q_tpy)*1000/8760, kgh_high = max(e60_keep$Q_tpy)*1000/8760,
             basis = sprintf("primary (HRRR, masked) %.0f kg/h, 95%% %.0f-%.0f; range = primary, other-source bins dropped, CCND wind", e60[1]$Q_tpy/8.76, e60[1]$lo/8.76, e60[1]$hi/8.76)),
  data.table(estimate = "Bottom-up (step 73)", id = "bottomup", kgh = b73("B. Measured"), kgh_low = b73("A + C."), kgh_high = b73("B'. "),
             basis = "central routes: IPCC liquid train + digester gas loss (low), Moore median (mid), Moore mean (high)"))
H[, `:=`(g_m3 = kgh*24e3/flow_m3d, g_m3_low = kgh_low*24e3/flow_m3d, g_m3_high = kgh_high*24e3/flow_m3d,
         kg_per_kg_bod = kgh*24/1e3/bod_t_d, kg_per_kg_bod_low = kgh_low*24/1e3/bod_t_d, kg_per_kg_bod_high = kgh_high*24/1e3/bod_t_d)]
# Car transects normalised with Hite's own October 2025 DMR influent (30-day mean BOD load and implied flow), matched in time
DMR <- fread(file.path(REF, "hite_dmr_influent_bod.csv"))[period_end == "2025-10-31"]
CAR_OCT <- H[id == "car", .(estimate = "Car transects, Oct 2025, October DMR normalisation", kgh, kgh_low, kgh_high, flow_mgd_oct = DMR$flow_mgd_implied,
  bod_mg_l_oct = DMR$bod_mg_l_30d_avg, bod_t_d_oct = DMR$bod_kg_d_30d_avg/1e3,
  g_m3 = kgh*24e3/(DMR$flow_mgd_implied*M3_PER_MG), g_m3_low = kgh_low*24e3/(DMR$flow_mgd_implied*M3_PER_MG), g_m3_high = kgh_high*24e3/(DMR$flow_mgd_implied*M3_PER_MG),
  kg_per_kg_bod = kgh*24/DMR$bod_kg_d_30d_avg, kg_per_kg_bod_low = kgh_low*24/DMR$bod_kg_d_30d_avg, kg_per_kg_bod_high = kgh_high*24/DMR$bod_kg_d_30d_avg)]
fwrite(CAR_OCT[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "hite_intensity_car_oct_dmr.csv")); print(CAR_OCT)

# ---------------- biogas mass balance: implied loss fraction E / (U + E) ----------------
# U = digester CH4 used (kg/h). E = estimate, all of it assumed to come from the biogas system (an upper bound on the loss
# fraction; liquid-train and sewer CH4 would lower it). EIA-923 U is matched in time: car = Oct 2025; van = mean over
# Feb 2023 - Jun 2025 (the campaign span); bottom-up = 2023-2025 mean. Flared gas is not in U (EIA counts gas burned for power and heat).
EIA <- fread(file.path(REF, "hite_eia923_monthly.csv"))[fuel_code == "OBG", .(mmbtu = sum(tot_mmbtu, na.rm = TRUE), hours = hours[1]), by = .(year, month)]
EIA[, ym := year*100 + month]; eu <- function(a, b) EIA[ym >= a & ym <= b, sum(mmbtu)*1055.06/55.5/sum(hours)]
vol_kgh <- function(mft3_d, frac) mft3_d*1e6*0.0283168*frac*0.678/24
US <- data.table(U_source = c("EIA-923, matched period", "Third-party plant profile, 2.5-3.0 Mft3/d x 55-65% CH4", "Metro Innovation Quarterly Sep 2022: 3.2 Mft3/d (unconfirmed as biogas) x 60%",
                              "Metro infrastructure plan 2020: ~1 million Dth/yr (all CH4 heat)", "RNG upgrading design capacity 3,000 scfm (4.32 Mft3/d) x 60%"),
                 U_low = c(NA, vol_kgh(2.5, 0.55), vol_kgh(3.2, 0.6), 1e6*1055.06/55.5/8766, vol_kgh(4.32, 0.6)),
                 U_high = c(NA, vol_kgh(3.0, 0.65), vol_kgh(3.2, 0.6), 1e6*1055.06/55.5/8766, vol_kgh(4.32, 0.6)))
UE <- c(car = eu(202510, 202510), cdphe = eu(202302, 202506), bottomup = eu(202301, 202512))
MB <- rbindlist(lapply(seq_len(nrow(H)), function(i) { h <- H[i]; rbindlist(lapply(seq_len(nrow(US)), function(j) { u <- US[j]
  ul <- if (j == 1) UE[[h$id]] else u$U_low; uh <- if (j == 1) UE[[h$id]] else u$U_high
  data.table(estimate = h$estimate, E_kgh = round(h$kgh), E_low = round(h$kgh_low), E_high = round(h$kgh_high), U_source = u$U_source,
             U_low_kgh = round(ul), U_high_kgh = round(uh), loss_central = round(h$kgh/(sqrt(ul*uh) + h$kgh), 3),
             loss_low = round(h$kgh_low/(uh + h$kgh_low), 3), loss_high = round(h$kgh_high/(ul + h$kgh_high), 3)) })) }))
fwrite(MB, file.path(OUT, "biogas_mass_balance.csv")); print(MB[, .(estimate = substr(estimate, 1, 22), U_source = substr(U_source, 1, 40), U_low_kgh, U_high_kgh, loss_central, loss_low, loss_high)])
# leakage partition: if the biogas system leaked a fraction f of the CH4 it makes, the loss is L = U f/(1 - f) with U the EIA-burned CH4
# (matched period); the rest of each estimate (E - L) is left for the liquid train, sludge handling, sewers and other sources.
LP <- rbindlist(lapply(seq_len(nrow(H)), function(i) { h <- H[i]; u <- UE[[h$id]]; f <- c(0.02, 0.05, 0.10, 0.15, 0.20, 0.30)
  data.table(estimate = h$estimate, E_kgh = round(h$kgh), E_low = round(h$kgh_low), E_high = round(h$kgh_high), U_eia_kgh = round(u), leak_fraction = f, leak_kgh = round(u*f/(1 - f)),
             unexplained_kgh = round(h$kgh - u*f/(1 - f)), unexplained_share = round(1 - u*f/(1 - f)/h$kgh, 3),
             unexplained_share_low_E = round(1 - u*f/(1 - f)/h$kgh_low, 3), unexplained_share_high_E = round(1 - u*f/(1 - f)/h$kgh_high, 3)) }))
fwrite(LP, file.path(OUT, "biogas_leak_partition.csv")); print(LP[, .(estimate = substr(estimate, 1, 22), leak_fraction, leak_kgh, unexplained_kgh, unexplained_share)])

# ---------------- what the factors predict for Hite ----------------
pred_kgh <- function(ef) ef*bod_t_d*1e3/24
ratio <- fac[name == "moore_measured_over_inventory"]
P <- data.table(reference = c("IPCC 2019 Tier 1, centralised aerobic", "Moore et al. 2023 US median", "Moore et al. 2023 US 90th percentile",
                              "IPCC Tier 1 x Moore measured/inventory ratio"),
                id = c("ipcc", "moore_median", "moore_p90", "ipcc_x_ratio"),
                ef_kg_per_kg_bod = c(v("ef_ipcc", "central"), v("ef_measured", "central"), v("ef_measured", "high"), v("ef_ipcc", "central")*ratio$value),
                ef_low = c(v("ef_ipcc", "low"), NA, NA, v("ef_ipcc", "central")*ratio$low), ef_high = c(v("ef_ipcc", "high"), NA, NA, v("ef_ipcc", "central")*ratio$high))
P[, `:=`(kgh = pred_kgh(ef_kg_per_kg_bod), kgh_low = pred_kgh(ef_low), kgh_high = pred_kgh(ef_high))][, g_m3 := kgh*24e3/flow_m3d]

# ---------------- BOD sensitivity ----------------
SHORT_TON_KG <- 907.18474
mh <- fread(file.path(REF, "metro_bod_history.csv"))[, bod_mg_l := bod_short_tons_day*SHORT_TON_KG/(flow_mgd*M3_PER_MG)*1e3]
stopifnot(all(abs(mh$bod_mg_l - mh$bod_mg_l_derived) < 1))
dmr <- fread(file.path(REF, "hite_dmr_influent_bod.csv"))[, period_end := as.IDate(period_end)]
dm <- function(from, to) dmr[period_end >= as.IDate(from) & period_end <= as.IDate(to), mean(bod_mg_l_30d_avg)]
BC <- data.table(case = c("used: Metro ACFR 2024 system (inputs file)", "Metro ACFR 2015-2024 system, lowest year", "Metro ACFR 2015-2024 system, highest year",
                          "Hite DMR influent, 2024 mean", "Hite DMR influent, 2023-2025 mean", "Hite DMR influent, Oct 2025 (car survey month)"),
                 id = c("used", "acfr_low", "acfr_high", "dmr_2024", "dmr_2023_2025", "dmr_oct2025"),
                 bod_mg_l = c(HITE_BOD_MG_L, min(mh$bod_mg_l), max(mh$bod_mg_l), dm("2024-01-01", "2024-12-31"), dm("2023-01-01", "2025-12-31"), dm("2025-10-01", "2025-10-31")),
                 note = c(bod_source, sprintf("year %d", mh[which.min(bod_mg_l)]$year), sprintf("year %d", mh[which.max(bod_mg_l)]$year),
                          "12 monthly 30-day averages", "36 monthly 30-day averages", "30-day average"))
BC[, flow_mgd := HITE_FLOW_MGD]
oct <- dmr[period_end == as.IDate("2025-10-31")]               # Oct 2025 DMR: 277 mg/L, 132,682 kg/d, implied flow 126.5 MGD
BC <- rbind(BC, data.table(case = "Hite DMR influent, Oct 2025, DMR load (DMR concentration and flow)", id = "dmr_oct2025_load", bod_mg_l = oct$bod_mg_l_30d_avg,
  note = sprintf("30-day averages: %.0f kg BOD5/d at %.0f mg/L (flow %.1f MGD implied by load / concentration)", oct$bod_kg_d_30d_avg, oct$bod_mg_l_30d_avg, oct$flow_mgd_implied),
  flow_mgd = oct$flow_mgd_implied))
BC[, bod_t_d := flow_mgd*M3_PER_MG*bod_mg_l/1e6]
for (k in c("ipcc", "moore_median", "moore_p90")) BC[, paste0("pred_", k, "_kg_hr") := P[id == k]$ef_kg_per_kg_bod*bod_t_d*1e3/24]
for (k in H$id) BC[, paste0(k, "_kg_per_kg_bod") := H[id == k]$kgh*24/1e3/bod_t_d]
BC[, bottomup_kg_per_kg_bod := NULL]          # step 73's bottom-up scales with its own BOD input; only the used case is consistent
num <- names(BC)[sapply(BC, is.numeric)]; BC[, (num) := lapply(.SD, signif, 3), .SDcols = num]
fwrite(BC, file.path(OUT, "bod_sensitivity.csv")); print(BC[, -"note"])

intens <- rbind(
  H[, .(type = "estimate", name = estimate, kgh, kgh_low, kgh_high, g_m3, g_m3_low, g_m3_high, kg_per_kg_bod, kg_per_kg_bod_low, kg_per_kg_bod_high, basis)],
  P[, .(type = "factor prediction", name = reference, kgh, kgh_low, kgh_high, g_m3, g_m3_low = kgh_low*24e3/flow_m3d, g_m3_high = kgh_high*24e3/flow_m3d,
        kg_per_kg_bod = ef_kg_per_kg_bod, kg_per_kg_bod_low = ef_low, kg_per_kg_bod_high = ef_high, basis = "factor x Hite BOD load")])
num <- names(intens)[sapply(intens, is.numeric)]; intens[, (num) := lapply(.SD, signif, 3), .SDcols = num]
intens[, `:=`(flow_mgd = HITE_FLOW_MGD, flow_m3d = round(flow_m3d), bod_mg_l = HITE_BOD_MG_L, bod_t_d = round(bod_t_d, 1), bod_source = bod_source)]
fwrite(intens, file.path(OUT, "hite_intensity.csv"))
rng <- fac[name == "plant_intensity_range"]
cat(sprintf("Literature whole-plant intensity range %.2f-%.0f g CH4/m3\n", rng$low, rng$high)); print(intens[, .(name, kgh, g_m3, kg_per_kg_bod)])

# ---------------- benchmark table ----------------
B <- rbind(bm[, .(plant, country, method, ch4_kgh_low, ch4_kgh_high, flow_m3d, source = source_url, note, hite = FALSE)],
           H[, .(plant = paste0("Hite: ", estimate), country = "US", method = c("car transects", "mobile lab", "bottom-up"), ch4_kgh_low = kgh_low, ch4_kgh_high = kgh_high,
                 flow_m3d = round(flow_m3d), source = "this repo", note = paste0("central ", round(kgh), " kg/h; ", basis), hite = TRUE)])
B[, `:=`(g_m3_low = signif(ch4_kgh_low*24e3/flow_m3d, 3), g_m3_high = signif(ch4_kgh_high*24e3/flow_m3d, 3))]
B[, `:=`(ch4_kgh_low = signif(ch4_kgh_low, 3), ch4_kgh_high = signif(ch4_kgh_high, 3))]
fwrite(B, file.path(OUT, "benchmark_table.csv"))

# ---------------- inventory status ----------------
S <- data.table(
  item = c("EPA GHGRP (Hite)", "EPA GHGRP (Suncor)", "GRA2PES waste sector prior", "EPA gridded methane inventory prior"),
  value = c("no record", "facility 1007923 (SUNCOR ENERGY (USA) COMMERCE CITY REFINERY), reporting 2015-2023", "about 385 kg CH4/h", "about 200-250 kg CH4/h"),
  scope = c("Metro Water Recovery Robert W. Hite Treatment Facility", "Suncor Commerce City refinery", "grid cell holding Hite and Suncor (combined)", "grid cell holding Hite and Suncor (combined)"),
  how = c("Envirofacts PUB_DIM_FACILITY: state CO and facility name containing METRO, state CO and name containing WASTEWATER, and zip 80229: all returned 0 rows (rechecked 2026-12-17; the same query form returns 14 rows for name containing SUNCOR)",
          "Envirofacts PUB_DIM_FACILITY facility_id 1007923",
          "value from project notes; the gridded files are not stored in this repo", "value from project notes; the gridded files are not stored in this repo"),
  query_url = c("https://data.epa.gov/efservice/pub_dim_facility/state/=/CO/facility_name/containing/METRO/json ; .../facility_name/containing/WASTEWATER/json ; https://data.epa.gov/efservice/pub_dim_facility/zip/=/80229/json",
                "https://data.epa.gov/efservice/pub_dim_facility/facility_id/=/1007923/json", "", ""))
fwrite(S, file.path(OUT, "inventory_status.csv"))

# ---------------- Fig 6 ----------------
F6 <- B[, .(label = ifelse(hite, sub("^Hite: ", "", plant), sprintf("%s\n(%s, %s)", plant, country, method)), hite, lo = ch4_kgh_low, hi = ch4_kgh_high,
            mid = ifelse(hite, H$kgh[match(sub("^Hite: ", "", plant), H$estimate)], NA_real_))]
F6 <- rbind(F6[hite == FALSE][order(-(lo + hi))], F6[hite == TRUE])
fwrite(rbind(F6[, .(series = ifelse(hite, "Hite", "other plant"), label, lo, mid, hi)],
             P[id != "ipcc_x_ratio", .(series = "factor prediction for Hite", label = reference, lo = NA, mid = signif(kgh, 3), hi = NA)]),
       file.path(FIG, "fig6_wwtp_benchmark.csv"))
png(file.path(FIG, "fig6_wwtp_benchmark.png"), width = 2600, height = 1900, res = 300, family = "sans")
par(mar = c(4, 16, 2.2, 1), mgp = c(2.2, 0.6, 0)); n <- nrow(F6); yy <- -(seq_len(n) + 0.8*F6$hite)
plot(NA, xlim = c(5, 1500), ylim = range(yy) + c(-0.6, 1.4), log = "x", yaxt = "n", xaxt = "n", xlab = "CH4 emission (kg/h)", ylab = "")
axis(1, at = c(5, 10, 20, 50, 100, 200, 500, 1000), labels = c(5, 10, 20, 50, 100, 200, 500, "1,000"), cex.axis = 0.75)
pc <- c(ipcc = "#7f8c8d", moore_median = "#8e44ad", moore_p90 = "#8e44ad"); pl <- c(ipcc = 2, moore_median = 2, moore_p90 = 3)
for (k in names(pc)) { x <- P[id == k]$kgh; r <- unlist(BC[id %in% c("acfr_low", "acfr_high"), paste0("pred_", k, "_kg_hr"), with = FALSE])
  rect(min(r), par("usr")[3], max(r), par("usr")[4], col = adjustcolor(pc[k], 0.12), border = NA); abline(v = x, lty = pl[k], col = pc[k]) }
text(P[id %in% names(pc)]$kgh, max(yy) + c(0.75, 1.15, 0.75), sprintf("%s\n%.0f", c("IPCC Tier 1", "Moore median", "Moore p90"), P[id %in% names(pc)]$kgh),
     cex = 0.55, col = pc[P[id %in% names(pc)]$id], pos = c(2, 4, 4), offset = 0.2)
col <- ifelse(F6$hite, "#c0392b", "#1b6ca8")
segments(F6$lo, yy, F6$hi, yy, col = col, lwd = ifelse(F6$hite, 3, 2))
pt <- F6$lo == F6$hi; points(F6$lo[pt], yy[pt], pch = 21, bg = col[pt], cex = 1)
points(F6$mid, yy, pch = 21, bg = col, cex = 1.1)
axis(2, at = yy[!F6$hite], labels = F6$label[!F6$hite], las = 1, cex.axis = 0.62, tick = FALSE)
axis(2, at = yy[F6$hite], labels = F6$label[F6$hite], las = 1, cex.axis = 0.62, tick = FALSE, font = 2, col.axis = "#c0392b")
mtext(sprintf("Hite: %.0f MGD, influent BOD %.0f mg/L (%s); %.0f t BOD/day; shading: BOD %.0f-%.0f mg/L (Metro 2015-24)",
              HITE_FLOW_MGD, HITE_BOD_MG_L, if (nzchar(Sys.getenv("HITE_BOD_MG_L"))) "set" else "Metro 2024", bod_t_d,
              BC[id == "acfr_low"]$bod_mg_l, BC[id == "acfr_high"]$bod_mg_l), side = 3, line = 0.6, cex = 0.5, adj = 0)
dev.off()

g <- function(k, col) intens[name == H[id == k]$estimate][[col]]; pp <- function(k) round(P[id == k]$kgh)
record("methane_benchmark", car_kg_per_kg_bod_oct_dmr = CAR_OCT$kg_per_kg_bod, car_g_m3_oct_dmr = CAR_OCT$g_m3, hite_flow_mgd = HITE_FLOW_MGD, hite_bod_mg_l = HITE_BOD_MG_L, hite_bod_t_day = round(bod_t_d, 1),
       car_g_per_m3 = g("car", "g_m3"), car_kg_per_kg_bod = g("car", "kg_per_kg_bod"),
       cdphe_g_per_m3_low = g("cdphe", "g_m3_low"), cdphe_g_per_m3_high = g("cdphe", "g_m3"), cdphe_kg_per_kg_bod_low = g("cdphe", "kg_per_kg_bod_low"), cdphe_kg_per_kg_bod_high = g("cdphe", "kg_per_kg_bod"),
       bottomup_g_per_m3_low = g("bottomup", "g_m3_low"), bottomup_g_per_m3_high = g("bottomup", "g_m3_high"),
       bottomup_kg_per_kg_bod_low = g("bottomup", "kg_per_kg_bod_low"), bottomup_kg_per_kg_bod_high = g("bottomup", "kg_per_kg_bod_high"),
       pred_ipcc_kg_hr = pp("ipcc"), pred_moore_median_kg_hr = pp("moore_median"), pred_moore_p90_kg_hr = pp("moore_p90"), pred_ipcc_x_ratio_kg_hr = pp("ipcc_x_ratio"),
       bod_acfr_low_mg_l = BC[id == "acfr_low"]$bod_mg_l, bod_acfr_high_mg_l = BC[id == "acfr_high"]$bod_mg_l,
       pred_ipcc_kg_hr_bod_range = unlist(BC[id %in% c("acfr_low", "acfr_high")]$pred_ipcc_kg_hr), pred_moore_median_kg_hr_bod_range = unlist(BC[id %in% c("acfr_low", "acfr_high")]$pred_moore_median_kg_hr),
       pred_moore_p90_kg_hr_bod_range = unlist(BC[id %in% c("acfr_low", "acfr_high")]$pred_moore_p90_kg_hr),
       car_kg_per_kg_bod_bod_range = unlist(BC[id %in% c("acfr_high", "acfr_low")]$car_kg_per_kg_bod),
       bod_hite_dmr_2024_mg_l = BC[id == "dmr_2024"]$bod_mg_l, bod_hite_dmr_2023_2025_mg_l = BC[id == "dmr_2023_2025"]$bod_mg_l,
       eia_u_oct2025_kg_hr = round(UE[["car"]]), eia_u_van_period_kg_hr = round(UE[["cdphe"]]), eia_u_2023_2025_kg_hr = round(UE[["bottomup"]]),
       loss_car_eia = MB[grepl("^Car", estimate) & U_source == "EIA-923, matched period"]$loss_central,
       loss_cdphe_eia = c(MB[grepl("^CDPHE", estimate) & U_source == "EIA-923, matched period"]$loss_low, MB[grepl("^CDPHE", estimate) & U_source == "EIA-923, matched period"]$loss_central),
       loss_bottomup_eia = c(MB[grepl("^Bottom", estimate) & U_source == "EIA-923, matched period"]$loss_low, MB[grepl("^Bottom", estimate) & U_source == "EIA-923, matched period"]$loss_high),
       ghgrp_hite_record = FALSE, ghgrp_suncor_facility_id = 1007923L, n_benchmark_plants = nrow(bm))
