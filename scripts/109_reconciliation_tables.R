# Step 109: reconciliation tables for the Suncor benzene and H2S numbers quoted in the paper (owner's review, 18 Dec 2026).
# Every value is read from an existing output; nothing is re-estimated. For each row: estimator, data and hours used,
# source geometry and height, wind, background, receptors, and the output it comes from, so the reasons the numbers differ
# are explicit. Rows from the Suncor import (suncor/ scripts 05 and 08) are read from suncor/results/ when the branch is
# merged, otherwise from the pushed branch origin/suncor-import via git (the check of 18 Dec 2026 reproduced both).
# Reported values: ERG, "Colorado Refinery Assessment", prepared for CDPHE APCD, 10 April 2026, Table 3-2 (Suncor Refinery
# Year 2022 Facility-Wide Emissions Comparisons), p. 3-4 (2022 NEI / EPA 2022v2 platform): benzene 0.73 tpy, H2S 4.5 tpy
# (fn. 4: the 2022 NEI H2S is CDPHE's submittal augmented with two TRI records); nearby sources within 3.5 miles, excluding
# Suncor: benzene 2.17, H2S 0. Verified 18 Dec 2026 against ~/Downloads/CDPHE REFINERY  ERG RPT__4_10_2026.pdf (not in the
# repo). NEI tons are US short tons; they are converted to metric t/yr here (x 0.90718) to compare with the estimates.
# TRI: data/reference/suncor_tri_benzene.csv (EPA Envirofacts TRI REST API, retrieved 19 Dec 2026; URL per row).
# Output: results/reconciliation/benzene.csv, h2s.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
OUT <- file.path(RESULTS, "reconciliation"); dir.create(OUT, FALSE)
# SUNCOR_RESULTS (optional): a local checkout's suncor/results, e.g. the suncor-import-fixes worktree, read first.
imp <- function(f, optional = FALSE) { for (p in c(file.path(Sys.getenv("SUNCOR_RESULTS", "/nonexistent"), f), file.path(.repo, "suncor", "results", f)))
    if (file.exists(p)) return(list(d = fread(p), src = file.path("suncor/results", f)))
  if (optional) { txt <- suppressWarnings(tryCatch(system2("git", c("-C", .repo, "show", paste0("origin/suncor-import-fixes:suncor/results/", f)), stdout = TRUE, stderr = FALSE), error = function(e) character()))
    if (length(txt) < 2) return(NULL); return(list(d = fread(text = paste(txt, collapse = "\n")), src = paste0("origin/suncor-import-fixes:suncor/results/", f))) }
  txt <- system2("git", c("-C", .repo, "show", paste0("origin/suncor-import:suncor/results/", f)), stdout = TRUE); stopifnot(length(txt) > 1)
  list(d = fread(text = paste(txt, collapse = "\n")), src = paste0("origin/suncor-import:suncor/results/", f)) }
r3 <- function(x) signif(x, 3); ST <- SHORT_TON_T   # US short ton -> metric t (R/config.R)
ERG <- "ERG (2026) Colorado Refinery Assessment for CDPHE APCD, Table 3-2, p. 3-4 (2022 NEI)"
# ---- benzene ----
# m8 primary: WebFIRE record (owner, 21 Dec 2026); m8w: EIP copies of the 2026 periods (sensitivity)
m8 <- imp("method325_suncor_benzene_rate_H3_fence_twoway_combined_webfire2026.csv", TRUE); m8w <- imp("method325_suncor_benzene_rate_H3_fence_twoway_combined.csv"); m8c <- imp("method325_suncor_benzene_rate_H3_fence_twoway_combined_to2025-12-31.csv", TRUE); m8s <- m8$d[model == "fS"]; m8j <- m8$d[model == "fS+fP+fH"]
m20 <- imp("method325_suncor_benzene_rate_H20_fence_twoway_combined.csv"); m20s <- m20$d[model == "fS"]
FF <- fread(file.path(RESULTS, "benzene_fenceline", "free_fits.csv"))[period == "2024-2025"]; IF <- fread(file.path(RESULTS, "benzene_fenceline", "inventory_forward.csv"))[period == "2024-2025"]
ff <- function(sh) FF[shapes == sh]; inv <- function(n) IF[inventory == n]
sun9 <- ff("suncor_southtanks_9m"); sunU <- ff("suncor_uniform_3m"); sun3 <- ff("suncor_southtanks_3m"); sun15 <- ff("suncor_southtanks_15m")
j <- FF[grepl("suncor_southtanks_9m", shapes) & grepl("p66_tanks_9m", shapes) & !grepl("nustar", shapes)][order(LOO_RMSE)][1]
jn <- FF[grepl("suncor_southtanks_9m", shapes) & grepl("nustar_tanks_9m", shapes) & !grepl("p66", shapes)][order(LOO_RMSE)][1]
row <- function(...) as.data.table(list(...))
B <- rbind(
 row(quantity = "Suncor benzene, Method 325 temporal fit (primary in suncor/08)", value = r3(m8s$Q_suncor_tpy), lo = r3(m8s$Q_lo), hi = r3(m8s$Q_hi), unit = "t/yr",
     estimator = "two-way FE (sampler + period) regression of 2-week sampler values on modelled footprint, NNLS; period-block bootstrap", data = sprintf("%d samples, %d two-week periods (fence Met 1 wind era); record: the facility's WebFIRE CEDRI reports June 2022 - September 2026, EIP copies 2018-2022 with field-blank averaging undone (owner's decision, 21 Dec 2026)", m8s$n, m8s$periods),
     geometry = "Suncor uniform over fence polygon, 3 m", wind = "Suncor fence Met 1", background = "sampler and period fixed effects", receptors = "16 Method 325 samplers", source = m8$src),
 row(quantity = "  same, with P66 and Hite as competing sources", value = r3(m8j$Q_suncor_tpy), lo = r3(m8j$Q_lo), hi = r3(m8j$Q_hi), unit = "t/yr", estimator = "as above", data = "as above",
     geometry = sprintf("as above; P66 %g, Hite %g t/yr fitted", r3(m8j$Q_p66_tpy), r3(m8j$Q_hite_tpy)), wind = "as above", background = "as above", receptors = "as above", source = m8$src),
 row(quantity = "  same, Suncor at 20 m (record with the EIP copies of 2026)", value = r3(m20s$Q_suncor_tpy), lo = r3(m20s$Q_lo), hi = r3(m20s$Q_hi), unit = "t/yr", estimator = "as above", data = "as above",
     geometry = "Suncor uniform over fence polygon, 20 m", wind = "as above", background = "as above", receptors = "as above", source = m20$src),
 if (!is.null(m8w)) row(quantity = "  same, EIP copies of the 2026 periods in place of the WebFIRE reports (sensitivity)", value = r3(m8w$d[model == "fS"]$Q_suncor_tpy), lo = r3(m8w$d[model == "fS"]$Q_lo), hi = r3(m8w$d[model == "fS"]$Q_hi), unit = "t/yr",
     estimator = "as above", data = sprintf("%d samples, %d periods", m8w$d[model == "fS"]$n, m8w$d[model == "fS"]$periods), geometry = "as above", wind = "as above", background = "as above", receptors = "as above", source = m8w$src),
 if (!is.null(m8c)) row(quantity = "  same, periods to 31 Dec 2025 only (sensitivity)", value = r3(m8c$d[model == "fS"]$Q_suncor_tpy), lo = r3(m8c$d[model == "fS"]$Q_lo), hi = r3(m8c$d[model == "fS"]$Q_hi), unit = "t/yr",
     estimator = "as above", data = sprintf("%d samples, %d periods", m8c$d[model == "fS"]$n, m8c$d[model == "fS"]$periods), geometry = "as above", wind = "as above", background = "as above", receptors = "as above", source = m8c$src),
 row(quantity = "Suncor benzene, reported 2022 (0.73 short tons)", value = r3(SUNCOR_BZ_REPORTED_TPY), lo = NA, hi = NA, unit = "t/yr", estimator = "inventory (2022 NEI)", data = "2022", geometry = "", wind = "", background = "", receptors = "",
     source = ERG),
 row(quantity = "Nearby sources within 3.5 miles, benzene, reported 2022 (excludes Suncor; 2.17 short tons)", value = r3(2.17*ST), lo = NA, hi = NA, unit = "t/yr", estimator = "inventory (2022 NEI)", data = "2022", geometry = "", wind = "", background = "", receptors = "",
     source = ERG),
 row(quantity = "Suncor benzene, spatial fit to sampler means, south tanks only", value = r3(sun9$Q_tpy_suncor_southtanks_9m), lo = NA, hi = NA, unit = "t/yr",
     estimator = sprintf("NNLS of 16 two-year sampler means on [1, footprint]; R2 %.2f, LOO RMSE %.2f ug/m3", sun9$R2, sun9$LOO_RMSE), data = "2024-2025 sampler means; 5-min footprints 2024-2025",
     geometry = "Plant 1 south tanks (OSM cluster a), 9.1 m", wind = "CM8-scaled regional (R/wind.R)", background = "one constant b0, fitted", receptors = "16 Method 325 samplers", source = "results/benzene_fenceline/free_fits.csv"),
 row(quantity = "  same, south tanks at 3 m / 15 m", value = NA, lo = r3(sun3$Q_tpy_suncor_southtanks_3m), hi = r3(sun15$Q_tpy_suncor_southtanks_15m), unit = "t/yr (3 m, 15 m)", estimator = "as above",
     data = "as above", geometry = "south tanks at 3 m and 15 m", wind = "as above", background = "as above", receptors = "as above", source = "results/benzene_fenceline/free_fits.csv"),
 row(quantity = "  same, south tanks + P66 tanks (best joint fit)", value = r3(j$Q_tpy_suncor_southtanks_9m), lo = NA, hi = NA, unit = "t/yr",
     estimator = sprintf("as above; P66 tanks %.2f t/yr; R2 %.2f, LOO RMSE %.2f", j$Q_tpy_p66_tanks_9m, j$R2, j$LOO_RMSE), data = "as above", geometry = "south tanks 9.1 m + P66 19 tanks 9.1 m", wind = "as above",
     background = "as above", receptors = "as above", source = "results/benzene_fenceline/free_fits.csv"),
 row(quantity = "  same, Suncor uniform over the fence (the suncor/08 geometry)", value = r3(sunU$Q_tpy_suncor_uniform_3m), lo = NA, hi = NA, unit = "t/yr",
     estimator = sprintf("as above; R2 %.2f", sunU$R2), data = "as above", geometry = "Suncor uniform over fence polygon, 3 m", wind = "as above", background = "as above", receptors = "as above", source = "results/benzene_fenceline/free_fits.csv"),
 row(quantity = sprintf("Forward model: hotspot excess predicted from %.2f (fit) / %.2f (reported 0.73 short tons) t/yr on the south tanks", m8s$Q_suncor_tpy, SUNCOR_BZ_REPORTED_TPY), value = NA, lo = r3(inv("Suncor_southtanks_fit")$pred_hot_excess), hi = r3(inv("Suncor_southtanks_0.73")$pred_hot_excess), unit = "ug/m3",
     estimator = "forward prediction, only b0 fitted", data = "as the spatial fit", geometry = "south tanks 9.1 m", wind = "CM8-scaled regional", background = "one constant b0",
     receptors = sprintf("hotspot (FL6, FL7, FL8, FL10) minus low group; observed %.2f ug/m3", inv("Suncor_southtanks_fit")$obs_hot_excess), source = "results/benzene_fenceline/inventory_forward.csv"),
 row(quantity = "Forward model: same rates spread uniformly over the fence", value = NA, lo = r3(inv("Suncor_uniform_fit")$pred_hot_excess), hi = r3(inv("Suncor_uniform_0.73")$pred_hot_excess), unit = "ug/m3",
     estimator = "as above", data = "as above", geometry = "uniform over fence, 3 m", wind = "as above", background = "as above", receptors = "as above", source = "results/benzene_fenceline/inventory_forward.csv"))
B[, why := c(
 "Uses period-to-period changes at each sampler as the fence wind shifts; the uniform-fence geometry spreads the source over 1.5 km, so it measures the whole facility's average, not the south hotspot.",
 "P66 and Hite take nothing, so the Suncor rate is unchanged.",
 "A 20 m release puts less at the samplers per g/s, so a larger rate is needed; the interval is wide.",
 if (!is.null(m8w)) "Same periods; the WebFIRE and EIP copies of 2026 differ slightly, and the rate moves within its interval.",
 if (!is.null(m8c)) "Fewer periods (2026 dropped), so a wider interval; still above the shuffled-period p95.",
 "Inventory value; not a measurement. Reported as 0.73 US short tons, 0.66 metric t; the forward scenarios use 0.66.",
 "Other facilities' reported benzene within 3.5 miles is three times Suncor's.",
 "Uses the spatial pattern (south samplers about twice the rest) of two-year means; needs a concentrated source next to FL6-FL10.",
 "The rate scales with release height because the footprint at the samplers falls with height.",
 "A second south-east source improves the fit, but only at a P66 rate far above its inventory.",
 "A uniform source cannot make the hotspot, so the spatial fit gives it nothing; the two estimators answer different questions.",
 "The reported/temporal rates on the south tanks reproduce only about a fifth of the observed hotspot excess.",
 "Spread over the whole fence the same rates predict no hotspot at all.")]
# ---- H2S ----
E <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & regime == "transport" & period == "2025" & target == "Suncor"]
G <- fread(file.path(RESULTS, "suncor_geometry", "summary.csv")); GB <- fread(file.path(RESULTS, "suncor_geometry", "by_site.csv"))
R5 <- fread(file.path(RESULTS, "three_facility_osse", "real_2025.csv")); c5 <- imp("cm2_suncor_rates_H3_roll.csv"); c5 <- list(d = c5$d[species == "h2s" & period == "all hours"], src = c5$src)
c20 <- imp("cm2_suncor_rates_H20_roll.csv"); c20 <- list(d = c20$d[species == "h2s" & period == "all hours"], src = c20$src)
SC <- fread(file.path(RESULTS, "refinery_scenarios", "fits.csv"))[scenario == "A_Suncor_only"]
g <- function(x) G[geometry == x]; gd <- function(x) sum(GB[geometry == x]$dominant_days); rr <- function(geo, tg) R5[geometry == geo & grepl("zeros", estimator) & target == tg]
H <- rbind(
 row(quantity = "Suncor H2S, reported 2022 (4.5 short tons)", value = r3(4.5*ST), lo = NA, hi = NA, unit = "t/yr", estimator = "inventory (2022 NEI: CDPHE submittal + two TRI records)", data = "2022", geometry = "", wind = "", background = "", receptors = "",
     source = ERG),
 row(quantity = "Suncor H2S, primary (step 30)", value = r3(E$site_median), lo = r3(E$ci_lo), hi = r3(E$ci_hi), unit = "t/yr", estimator = "zeros-retained ratio sum(enh)/sum(footprint) on Suncor-dominant transport steps (dominance 0.3), median over 8 sites; day-block bootstrap",
     data = sprintf("2025 transport hours, %d site-days with dominant steps", gd("point_20m")), geometry = "point at SOURCES$Suncor, 20 m", wind = "CM8-scaled regional", background = "centred 6-h rolling 10th percentile", receptors = "8 CCND sites", source = "results/estimates.csv"),
 row(quantity = "  same, point at 3 m", value = r3(g("point_3m")$site_median), lo = r3(g("point_3m")$ci_lo), hi = r3(g("point_3m")$ci_hi), unit = "t/yr", estimator = "as above", data = sprintf("%d site-days", gd("point_3m")),
     geometry = "point, 3 m", wind = "as above", background = "as above", receptors = "as above", source = "results/suncor_geometry/summary.csv"),
 row(quantity = "  same, uniform over the fence polygon at 3 m", value = r3(g("fence_3m")$site_median), lo = r3(g("fence_3m")$ci_lo), hi = r3(g("fence_3m")$ci_hi), unit = "t/yr", estimator = "as above",
     data = sprintf("%d site-days", gd("fence_3m")), geometry = "75 points over the fence polygon, 3 m", wind = "as above", background = "as above", receptors = "as above", source = "results/suncor_geometry/summary.csv"),
 row(quantity = "  fence area 3 m, near sites only (CM2, CM8)", value = NA, lo = r3(min(GB[geometry == "fence_3m" & site %in% c("CM2", "CM8")]$Q_tpy)), hi = r3(max(GB[geometry == "fence_3m" & site %in% c("CM2", "CM8")]$Q_tpy)), unit = "t/yr (range)",
     estimator = "as above, per site", data = "", geometry = "as above", wind = "as above", background = "as above", receptors = "CM2, CM8 (1.3-1.4 km)", source = "results/suncor_geometry/by_site.csv"),
 row(quantity = "Suncor + P66 combined, P66 as its own source (step 100, real data)", value = r3(rr("repo", "Suncor + P66")$Q_tpy), lo = r3(rr("repo", "Suncor + P66")$lo), hi = r3(rr("repo", "Suncor + P66")$hi), unit = "t/yr",
     estimator = "zeros-retained ratio, dominance tested against Hite, asphalt and P66; median over 8 sites", data = "2025 transport", geometry = "Suncor point 20 m (repo); P66 50% tanks + 50% rack", wind = "CM8-scaled regional",
     background = "rolling 10th percentile", receptors = "8 CCND sites", source = "results/three_facility_osse/real_2025.csv"),
 row(quantity = "  same, matched geometry", value = r3(rr("matched", "Suncor + P66")$Q_tpy), lo = r3(rr("matched", "Suncor + P66")$lo), hi = r3(rr("matched", "Suncor + P66")$hi), unit = "t/yr", estimator = "as above",
     data = "as above", geometry = "Suncor fence area 3 m; P66 as above", wind = "as above", background = "as above", receptors = "as above", source = "results/three_facility_osse/real_2025.csv"),
 row(quantity = "Suncor H2S at CM2 only (suncor/05)", value = r3(c5$d$Q_tpy), lo = r3(c5$d$Q_lo), hi = r3(c5$d$Q_hi), unit = "t/yr", estimator = "zeros-retained ratio on steps where Suncor >= 80% of Suncor + Hite + P66 footprint; week-block bootstrap",
     data = sprintf("%d 5-min steps, 2025, ws >= 0.5 m/s", c5$d$n_steps), geometry = "fence area, 3 m", wind = "CM2's own vane", background = "CM2 rolling 10th percentile", receptors = "CM2", source = c5$src),
 row(quantity = "  same, 20 m", value = r3(c20$d$Q_tpy), lo = r3(c20$d$Q_lo), hi = r3(c20$d$Q_hi), unit = "t/yr", estimator = "as above", data = sprintf("%d steps", c20$d$n_steps), geometry = "fence area, 20 m",
     wind = "as above", background = "as above", receptors = "CM2", source = c20$src),
 row(quantity = "Suncor H2S, CM2 sector NNLS (step 102 scenario A)", value = r3(SC$Q_tpy_Suncor), lo = NA, hi = NA, unit = "t/yr", estimator = "NNLS of CM2 hourly enhancement on footprints (Hite, Suncor, asphalt) over all CM2 transport hours",
     data = sprintf("%d CM2 sector hours", SC$cm2_sector_hours), geometry = "fence area, 3 m", wind = "CM8-scaled regional", background = "rolling 10th percentile", receptors = "CM2", source = "results/refinery_scenarios/fits.csv"))
H[, why := c(
 "Inventory value; not a measurement. Nearby sources within 3.5 miles report no H2S.",
 "Paper primary; same estimator and geometry convention as Hite.",
 "Release height matters little (-3%).",
 "Spreading the source widens the angular sector where Suncor 'dominates' at far sites; more observed enhancement (other sources in that sector) is admitted while the modelled footprint barely grows, so far-site ratios inflate and the 8-site median rises 2.4x.",
 "At the sites that see the refinery best the geometries agree.",
 "Adding P66 to the dominance test removes hours where P66 could contribute; the combined complex is well recovered in simulation (step 100), the split is not.",
 "Matched geometry gives the same combined rate within its interval.",
 "Single near-field site with its own wind; agrees with the near-site values.",
 "Height sensitivity at CM2.",
 "Uses all CM2 transport hours rather than dominant steps only.")]
# TRI Form R benzene air releases (EPA Envirofacts, data/reference/suncor_tri_benzene.csv; one TRI facility, 80022CNCDN5801B; the
# site's earlier ID 80022CLRDR5800B, Colorado Refining Co, last reported in 2004). Pounds -> metric t.
TRI <- fread(file.path(REPO, "data", "reference", "suncor_tri_benzene.csv")); LB <- 0.45359237e-3
TRI <- rbind(TRI[, .(reporting_year, what = medium, t = release_lb*LB, url = source_url, trifid)],
             TRI[, .(what = "total air (fugitive + stack)", t = sum(release_lb)*LB, url = source_url[1], trifid = trifid[1]), by = reporting_year])
B[, year := NA_integer_]
B <- rbind(B, TRI[order(reporting_year, what), .(quantity = sprintf("Suncor benzene, TRI Form R %s, reporting year %d", what, reporting_year), value = round(t, 3), lo = NA_real_, hi = NA_real_,
  unit = "t/yr", estimator = "inventory (TRI Form R, facility estimate)", data = as.character(reporting_year), geometry = "", wind = "", background = "", receptors = "",
  source = sprintf("EPA Envirofacts TRI, TRIFID %s: %s", trifid, url), why = "Facility-reported estimate (basis code O, other approaches); not a measurement.", year = reporting_year)], fill = TRUE)
fwrite(B, file.path(OUT, "benzene.csv")); fwrite(H, file.path(OUT, "h2s.csv"))
options(width = 250); print(B[, .(quantity, value, lo, hi, unit, geometry, wind)]); print(H[, .(quantity, value, lo, hi, geometry, wind, receptors)])
