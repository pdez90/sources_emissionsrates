# Step 73: what Hite should emit as CH4, from its size (ported from satellite step 09). No measurements. Every input, with its
# source, is in data/reference/methane_hite_bottomup_inputs.csv: swap in a better number (Metro Water Recovery's own influent BOD
# or digester-gas meter) and rerun. Three routes to a whole- or part-plant rate (kg CH4/h):
#   A. IPCC 2019 Refinement Tier 1, centralised aerobic treatment, EF = Bo x MCF per kg BOD (liquid train only; what national
#      inventories assume);
#   B. measured whole-plant factors, 63 US plants (Moore et al. 2023), per g BOD5 (includes digesters / sludge where present);
#   C. digester-gas loss: digester CH4 x the fraction that escapes (tracer measurements, Scheutz & Fredenslund 2019). Digester CH4
#      (primary) = CH4 burned in the cogeneration plant from EIA-923 (step 10, data/reference/hite_eia923_monthly.csv; OBG heat at
#      HHV 55.5 MJ/kg; 2023-2025 mean, range = lowest and highest annual mean). This is gas used, a lower bound on gas made (flared
#      and lost gas are not in it). C' keeps the earlier third-party plant-profile biogas (2.5-3.0 Mft3/d x 55-65% CH4) as a sensitivity.
# And the reverse: what emission factor / gas loss the top-down rates imply (aircraft ~600 kg/h, METHANE_AIRCRAFT_KGH; car transects
# from step 71 if it has run; CDPHE mobile-lab estimate from step 60 if present). Geometry plays no part here.
# BOD load (t/day) = flow x measured influent concentration (259 mg/L, Metro 2024 ACFR), the same load as step 74; low / high
# carry the flow range (120-140 MGD). (Until 2026-12-17 the central load averaged this with population x the IPCC per-capita
# default, which put routes A and B on a higher load than step 74.) Route C applies the loss fraction f to CH4 produced:
# loss = burned x f / (1 - f), as in the step-74 leak partition (previously burned x f).
# Outputs: results/methane/methane_bottom_up.csv, methane_bottom_up_implied.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "methane"); dir.create(OUT, showWarnings = FALSE)
inp <- fread(file.path(REPO, "data", "reference", "methane_hite_bottomup_inputs.csv"))
v <- function(n, col) inp[name == n][[col]]
M3_PER_MG <- 3785.41; M3_PER_FT3 <- 0.0283168; CH4_KG_M3 <- 0.678          # kg CH4 per m3 at 15 C, 1 atm (standard cubic foot basis)
AIRCRAFT_KGH <- as.numeric(envpath("METHANE_AIRCRAFT_KGH", "600"))

lv <- c("low", "central", "high")
bod <- sapply(lv, function(l) v("flow", l)*M3_PER_MG*v("bod_conc", l)/1e6)
gas_profile <- sapply(lv, function(l) v("biogas", l)*v("biogas_ch4", l))*1e6*M3_PER_FT3*CH4_KG_M3/24  # kg CH4/h, third-party profile
eia <- fread(file.path(REPO, "data", "reference", "hite_eia923_monthly.csv"))[fuel_code == "OBG" & year %in% 2023:2025]
eia_y <- eia[, .(kgh = sum(tot_mmbtu, na.rm = TRUE)*1055.06/55.5/sum(unique(data.table(month, hours))$hours)), by = year]
eia_all <- eia[, sum(tot_mmbtu, na.rm = TRUE)]*1055.06/55.5/eia[, sum(unique(data.table(year, month, hours))$hours)]
gas <- c(low = min(eia_y$kgh), central = eia_all, high = max(eia_y$kgh))                              # kg CH4/h used (EIA-923)
kgh <- function(ef, load) ef*load*1e3/24
route <- function(label, x) data.table(route = label, low = round(x[1]), central = round(x[2]), high = round(x[3]), unit = "kg CH4/h")
A <- sapply(lv, function(l) kgh(v("ef_ipcc", l), bod[l])); B <- sapply(lv, function(l) kgh(v("ef_measured", l), bod[l]))
Bm <- kgh(v("ef_measured_mean", "central"), bod); lossf <- function(f) f/(1 - f); C <- sapply(lv, function(l) lossf(v("gas_loss", l))*gas[l]); Cp <- sapply(lv, function(l) lossf(v("gas_loss", l))*gas_profile[l])
est <- rbind(route("A. IPCC Tier 1, aerobic liquid train only", A), route("B. Measured US whole-plant factors (median, 10th-90th pct)", B),
             route(sprintf("B'. Measured US whole-plant factors, mean (%.3f)", v("ef_measured_mean", "central")), Bm),
             route("C. Digester gas loss only (EIA-923 digester CH4)", C), route("A + C. Inventory liquid train plus digester gas loss", A + C),
             route("C'. Digester gas loss only (third-party profile biogas; sensitivity)", Cp))

# top-down rates to compare
td <- data.table(estimate = "Aircraft inversion (order of magnitude)", kg_hr = AIRCRAFT_KGH, low = NA_real_, high = NA_real_)
f71 <- file.path(OUT, "methane_car_flux_summary.csv")
if (file.exists(f71)) { s <- fread(f71)[variant == "split, Birch else CM8, min 0.8" & subset == "ethane-free"]
  if (nrow(s)) td <- rbind(td, data.table(estimate = "Car transects, Oct 2025 (step 71; area split, ethane-free, median and range)", kg_hr = s$Q_median, low = s$Q_min, high = s$Q_max)) }
f60 <- file.path(OUT, "methane_hite_emission.csv")
if (file.exists(f60)) { e <- fread(f60)[tracer == "ch4"][1]                     # step 60 primary row: HRRR wind, hotspots + WNW masked (t/yr)
  if (nrow(e) && is.finite(e$Q_tpy)) td <- rbind(td, data.table(estimate = paste0("CDPHE mobile labs, daytime 2023-2025 (step 60; ", e$variant, ")"),
    kg_hr = e$Q_tpy*1000/8760, low = e$lo*1000/8760, high = e$hi*1000/8760)) }
implied <- td[, .(estimate, kg_hr = round(kg_hr), range_kg_hr = ifelse(is.na(low), "", sprintf("%.0f-%.0f", low, high)),
                  ef_g_per_g_bod_central = round(kg_hr*24/1e3/bod["central"], 3),
                  ef_range_over_bod_load = sprintf("%.3f-%.3f", kg_hr*24/1e3/bod["high"], kg_hr*24/1e3/bod["low"]),
                  g_ch4_per_m3_treated = round(kg_hr*24*1e3/(v("flow", "central")*M3_PER_MG)),
                  pct_of_eia_ch4_used_central = round(100*kg_hr/gas["central"], 1),
                  pct_of_eia_ch4_used_range = sprintf("%.0f-%.0f", 100*kg_hr/gas["high"], 100*kg_hr/gas["low"]))]
ctx <- data.table(quantity = c("BOD load used (t BOD/day, low / central / high)", "Digester CH4 used in the CHP plant, EIA-923 2023-2025 (kg/h, lowest year / mean / highest year)",
                               "Digester CH4 from the third-party profile biogas (kg/h; sensitivity)", "Measured US whole-plant EFs (g CH4/g BOD5)", "Whole-plant literature range per volume (g CH4/m3)", "Measured digester gas losses"),
                  value = c(sprintf("%.0f / %.0f / %.0f", bod[1], bod[2], bod[3]), sprintf("%.0f / %.0f / %.0f", gas[1], gas[2], gas[3]), sprintf("%.0f / %.0f / %.0f", gas_profile[1], gas_profile[2], gas_profile[3]),
                            
                            "median 0.034, mean 0.057, 90th percentile 0.099 (Moore et al. 2023)", "0.01-110 (Song et al. 2023 review)",
                            "0.4-14.9% (Scheutz & Fredenslund 2019)"))
fwrite(est, file.path(OUT, "methane_bottom_up.csv")); fwrite(implied, file.path(OUT, "methane_bottom_up_implied.csv"))
fwrite(ctx, file.path(OUT, "methane_bottom_up_context.csv"))
cat("\nBottom-up CH4 for Hite (kg/h):\n"); print(est)
cat("\nWhat the top-down rates imply:\n"); print(implied); print(ctx)
record("methane_bottom_up", ipcc_central_kg_hr = est$central[1], measured_median_central_kg_hr = est$central[2], gas_loss_central_kg_hr = est$central[4],
       aircraft_implied_ef = implied$ef_g_per_g_bod_central[1])
