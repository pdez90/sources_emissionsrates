# Step 73: what Hite should emit as CH4, from its size (ported from satellite step 09). No measurements. Every input, with its
# source, is in data/reference/methane_hite_bottomup_inputs.csv: swap in a better number (Metro Water Recovery's own influent BOD
# or digester-gas meter) and rerun. Three routes to a whole- or part-plant rate (kg CH4/h):
#   A. IPCC 2019 Refinement Tier 1, centralised aerobic treatment, EF = Bo x MCF per kg BOD (liquid train only; what national
#      inventories assume);
#   B. measured whole-plant factors, 63 US plants (Moore et al. 2023), per g BOD5 (includes digesters / sludge where present);
#   C. digester-gas loss: biogas CH4 made x the fraction that escapes (tracer measurements, Scheutz & Fredenslund 2019).
# And the reverse: what emission factor / gas loss the top-down rates imply (aircraft ~600 kg/h, METHANE_AIRCRAFT_KGH; car transects
# from step 71 if it has run; CDPHE mobile-lab estimate from step 60 if present). Geometry plays no part here.
# BOD load (t/day): low = flow x assumed concentration; high = population x per-capita default; central = their midpoint.
# Outputs: results/methane/methane_bottom_up.csv, methane_bottom_up_implied.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "methane"); dir.create(OUT, showWarnings = FALSE)
inp <- fread(file.path(REPO, "data", "reference", "methane_hite_bottomup_inputs.csv"))
v <- function(n, col) inp[name == n][[col]]
M3_PER_MG <- 3785.41; M3_PER_FT3 <- 0.0283168; CH4_KG_M3 <- 0.678          # kg CH4 per m3 at 15 C, 1 atm (standard cubic foot basis)
AIRCRAFT_KGH <- as.numeric(envpath("METHANE_AIRCRAFT_KGH", "600"))

bod_low <- v("flow", "central")*M3_PER_MG*v("bod_conc", "low")/1e6; bod_high <- v("population", "central")*v("bod_percap", "high")/1e3
bod <- c(low = bod_low, central = (bod_low + bod_high)/2, high = bod_high)
lv <- c("low", "central", "high")
gas <- sapply(lv, function(l) v("biogas", l)*v("biogas_ch4", l))*1e6*M3_PER_FT3*CH4_KG_M3/24          # kg CH4/h made in digesters
kgh <- function(ef, load) ef*load*1e3/24
route <- function(label, x) data.table(route = label, low = round(x[1]), central = round(x[2]), high = round(x[3]), unit = "kg CH4/h")
A <- sapply(lv, function(l) kgh(v("ef_ipcc", l), bod[l])); B <- sapply(lv, function(l) kgh(v("ef_measured", l), bod[l]))
Bm <- kgh(v("ef_measured_mean", "central"), bod); C <- sapply(lv, function(l) v("gas_loss", l)*gas[l])
est <- rbind(route("A. IPCC Tier 1, aerobic liquid train only", A), route("B. Measured US whole-plant factors (median, 10th-90th pct)", B),
             route(sprintf("B'. Measured US whole-plant factors, mean (%.3f)", v("ef_measured_mean", "central")), Bm),
             route("C. Digester gas loss only", C), route("A + C. Inventory liquid train plus digester gas loss", A + C))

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
                  pct_of_digester_ch4_central = round(100*kg_hr/gas["central"], 1),
                  pct_of_digester_ch4_range = sprintf("%.0f-%.0f", 100*kg_hr/gas["high"], 100*kg_hr/gas["low"]))]
ctx <- data.table(quantity = c("BOD load used (t BOD/day, low / central / high)", "Digester CH4 made (kg/h, low / central / high)",
                               "Measured US whole-plant EFs (g CH4/g BOD5)", "Whole-plant literature range per volume (g CH4/m3)", "Measured digester gas losses"),
                  value = c(sprintf("%.0f / %.0f / %.0f", bod[1], bod[2], bod[3]), sprintf("%.0f / %.0f / %.0f", gas[1], gas[2], gas[3]),
                            "median 0.034, mean 0.057, 90th percentile 0.099 (Moore et al. 2023)", "0.01-110 (Song et al. 2023 review)",
                            "0.4-14.9% (Scheutz & Fredenslund 2019)"))
fwrite(est, file.path(OUT, "methane_bottom_up.csv")); fwrite(implied, file.path(OUT, "methane_bottom_up_implied.csv"))
fwrite(ctx, file.path(OUT, "methane_bottom_up_context.csv"))
cat("\nBottom-up CH4 for Hite (kg/h):\n"); print(est)
cat("\nWhat the top-down rates imply:\n"); print(implied); print(ctx)
record("methane_bottom_up", ipcc_central_kg_hr = est$central[1], measured_median_central_kg_hr = est$central[2], gas_loss_central_kg_hr = est$central[4],
       aircraft_implied_ef = implied$ef_g_per_g_bod_central[1])
