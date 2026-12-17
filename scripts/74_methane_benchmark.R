# Step 74: Hite CH4 against other measured wastewater plants and against the per-BOD emission factors; inventory status.
# Inputs (all committed):
#   data/reference/methane_hite_bottomup_inputs.csv  Hite flow (MGD), influent BOD (mg/L, ASSUMED), IPCC and Moore et al. 2023 factors
#   data/reference/wwtp_methane_factors.csv           factors not already in the inputs file (Moore measured/inventory ratio, intensity range)
#   data/reference/wwtp_methane_benchmarks.csv        measured CH4 at other plants, with sources
#   results/methane/{methane_car_flux_summary, methane_hite_emission, methane_bottom_up}.csv  Hite estimates (steps 60, 71, 73)
# BOD: one parameter, HITE_BOD_MG_L. It defaults to the inputs file's bod_conc (250 mg/L, an assumed typical US influent); set the
#   environment variable HITE_BOD_MG_L (or edit the inputs file) to Metro Water Recovery's measured influent BOD5 and rerun.
#   Unlike step 73 (whose central BOD load averages flow x concentration with population x per-capita), the load here is flow x concentration only.
# Outputs: results/methane/benchmark_table.csv, hite_intensity.csv, inventory_status.csv; results/paper_figs/fig6_wwtp_benchmark.{png,csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "methane"); FIG <- file.path(RESULTS, "paper_figs"); dir.create(FIG, showWarnings = FALSE, recursive = TRUE)
REF <- file.path(REPO, "data", "reference")
inp <- fread(file.path(REF, "methane_hite_bottomup_inputs.csv")); v <- function(n, col) inp[name == n][[col]]
fac <- fread(file.path(REF, "wwtp_methane_factors.csv")); bm <- fread(file.path(REF, "wwtp_methane_benchmarks.csv"))
M3_PER_MG <- 3785.41

# ---------------- Hite size ----------------
HITE_FLOW_MGD <- v("flow", "central")
HITE_BOD_MG_L <- as.numeric(envpath("HITE_BOD_MG_L", as.character(v("bod_conc", "low"))))   # <- replace with Metro's measured influent BOD5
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

# ---------------- what the factors predict for Hite ----------------
pred_kgh <- function(ef) ef*bod_t_d*1e3/24
ratio <- fac[name == "moore_measured_over_inventory"]
P <- data.table(reference = c("IPCC 2019 Tier 1, centralised aerobic", "Moore et al. 2023 US median", "Moore et al. 2023 US 90th percentile",
                              "IPCC Tier 1 x Moore measured/inventory ratio"),
                id = c("ipcc", "moore_median", "moore_p90", "ipcc_x_ratio"),
                ef_kg_per_kg_bod = c(v("ef_ipcc", "central"), v("ef_measured", "central"), v("ef_measured", "high"), v("ef_ipcc", "central")*ratio$value),
                ef_low = c(v("ef_ipcc", "low"), NA, NA, v("ef_ipcc", "central")*ratio$low), ef_high = c(v("ef_ipcc", "high"), NA, NA, v("ef_ipcc", "central")*ratio$high))
P[, `:=`(kgh = pred_kgh(ef_kg_per_kg_bod), kgh_low = pred_kgh(ef_low), kgh_high = pred_kgh(ef_high))][, g_m3 := kgh*24e3/flow_m3d]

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
for (k in names(pc)) { x <- P[id == k]$kgh; abline(v = x, lty = pl[k], col = pc[k]) }
text(P[id %in% names(pc)]$kgh, max(yy) + c(0.75, 1.15, 0.75), sprintf("%s\n%.0f", c("IPCC Tier 1", "Moore median", "Moore p90"), P[id %in% names(pc)]$kgh),
     cex = 0.55, col = pc[P[id %in% names(pc)]$id], pos = c(2, 4, 4), offset = 0.2)
col <- ifelse(F6$hite, "#c0392b", "#1b6ca8")
segments(F6$lo, yy, F6$hi, yy, col = col, lwd = ifelse(F6$hite, 3, 2))
pt <- F6$lo == F6$hi; points(F6$lo[pt], yy[pt], pch = 21, bg = col[pt], cex = 1)
points(F6$mid, yy, pch = 21, bg = col, cex = 1.1)
axis(2, at = yy[!F6$hite], labels = F6$label[!F6$hite], las = 1, cex.axis = 0.62, tick = FALSE)
axis(2, at = yy[F6$hite], labels = F6$label[F6$hite], las = 1, cex.axis = 0.62, tick = FALSE, font = 2, col.axis = "#c0392b")
mtext(sprintf("Hite: %.0f MGD, influent BOD %.0f mg/L (%s); factor predictions = factor x %.0f t BOD/day", HITE_FLOW_MGD, HITE_BOD_MG_L,
              if (nzchar(Sys.getenv("HITE_BOD_MG_L"))) "set" else "assumed", bod_t_d), side = 3, line = 0.6, cex = 0.55, adj = 0)
dev.off()

g <- function(k, col) intens[name == H[id == k]$estimate][[col]]; pp <- function(k) round(P[id == k]$kgh)
record("methane_benchmark", hite_flow_mgd = HITE_FLOW_MGD, hite_bod_mg_l = HITE_BOD_MG_L, hite_bod_t_day = round(bod_t_d, 1),
       car_g_per_m3 = g("car", "g_m3"), car_kg_per_kg_bod = g("car", "kg_per_kg_bod"),
       cdphe_g_per_m3_low = g("cdphe", "g_m3_low"), cdphe_g_per_m3_high = g("cdphe", "g_m3"), cdphe_kg_per_kg_bod_low = g("cdphe", "kg_per_kg_bod_low"), cdphe_kg_per_kg_bod_high = g("cdphe", "kg_per_kg_bod"),
       bottomup_g_per_m3_low = g("bottomup", "g_m3_low"), bottomup_g_per_m3_high = g("bottomup", "g_m3_high"),
       bottomup_kg_per_kg_bod_low = g("bottomup", "kg_per_kg_bod_low"), bottomup_kg_per_kg_bod_high = g("bottomup", "kg_per_kg_bod_high"),
       pred_ipcc_kg_hr = pp("ipcc"), pred_moore_median_kg_hr = pp("moore_median"), pred_moore_p90_kg_hr = pp("moore_p90"), pred_ipcc_x_ratio_kg_hr = pp("ipcc_x_ratio"),
       ghgrp_hite_record = FALSE, ghgrp_suncor_facility_id = 1007923L, n_benchmark_plants = nrow(bm))
