# Paths, site/source coordinates and constants.
# Raw-data locations can be overridden with environment variables EMIS_RAW_CCND, EMIS_RAW_BIRCH, EMIS_RAW_DEN.
suppressPackageStartupMessages({ library(data.table) })

find_repo <- function() {
  d <- normalizePath(getwd())
  while (!file.exists(file.path(d, "R", "config.R"))) {
    p <- dirname(d); if (p == d) stop("run from inside the sources_emissionsrates repo"); d <- p
  }
  d
}
REPO      <- if (exists(".repo")) .repo else find_repo()
PROJECT   <- dirname(REPO)                                   # h2s_wwtp_paper/
envpath   <- function(var, default) { v <- Sys.getenv(var); if (nzchar(v)) v else default }
RAW_CCND  <- envpath("EMIS_RAW_CCND",  file.path(PROJECT, "ccnd_network"))
RAW_BIRCH <- envpath("EMIS_RAW_BIRCH", file.path(PROJECT, "cdphe_birch_st_ADCO", "mtgoat"))
RAW_DEN   <- envpath("EMIS_RAW_DEN",   file.path(PROJECT, "noaa_isd"))
AERMOD_DIR <- file.path(REPO, "data", "aermod")                 # AERMOD inputs + dated footprints (step 127)
AERMOD_FP  <- file.path(AERMOD_DIR, "aermod_footprints.csv.gz")
RAW_NATIVE <- envpath("EMIS_RAW_NATIVE", file.path(PROJECT, "ccnd_native_5min"))   # Onterris native 5-min files (2024, 2025)
RAW_MOBILE <- envpath("EMIS_RAW_MOBILE", file.path(dirname(dirname(PROJECT)), "Suncor", "mobile.RData"))   # CDPHE mobile labs (1 Hz, df_out)
RAW_ROADS  <- envpath("EMIS_RAW_ROADS",  file.path(dirname(dirname(PROJECT)), "Suncor", "all_colorado_roads.RData"))  # TIGER roads (sf)
INTERIM   <- envpath("EMIS_INTERIM", file.path(REPO, "data", "interim"))   # cache (not committed); EMIS_INTERIM: steps 163-164 run copies
PROCESSED <- file.path(REPO, "data", "processed")           # compact inputs (committed)
RESULTS   <- envpath("EMIS_RESULTS", file.path(REPO, "results"))           # EMIS_RESULTS: steps 163-164 rerun other steps into a temporary copy
for (p in c(INTERIM, PROCESSED, RESULTS)) dir.create(p, showWarnings = FALSE, recursive = TRUE)

TZ_MST <- "Etc/GMT+7"        # fixed Mountain Standard Time (UTC-7), used for every timestamp in the pipeline

# Site positions and instruments by date (Onterris, relayed 18 Dec 2026): data/reference/ccnd_site_history.csv. SITES holds the
# H2S-analyser position valid on SITE_REF_DATE (mid-2025, the primary analysis year); footprint(..., t = ) and site_ll(site, t)
# use the position valid at each time. Before 18 Dec 2026 SITES held the pre-2025 CM2 (rooftop) and CM10 positions and the
# pre-13 Mar 2025 CM9 position (48th & Race) for every date.
SITE_HISTORY <- local({ h <- read.csv(file.path(REPO, "data", "reference", "ccnd_site_history.csv"), comment.char = "#", stringsAsFactors = FALSE, na.strings = "")
  h$from_t <- as.POSIXct(ifelse(is.na(h$from), "1900-01-01", h$from), tz = TZ_MST); h$to_t <- as.POSIXct(ifelse(is.na(h$to), "2100-01-01", h$to), tz = TZ_MST); h })
SITE_REF_DATE <- as.POSIXct("2025-07-01", tz = TZ_MST)
site_hist <- function(site, component = "h2s") SITE_HISTORY[SITE_HISTORY$site == site & SITE_HISTORY$component == component, ]
site_at <- function(site, t, component = "h2s") { h <- site_hist(site, component); j <- vapply(as.numeric(t), function(x) { k <- which(as.numeric(h$from_t) <= x & x < as.numeric(h$to_t)); if (length(k)) k[1] else NA_integer_ }, 1L); h[j, ] }
site_ll <- function(site, t, component = "h2s") { h <- site_at(site, t, component); cbind(lat = h$lat, lon = h$lon) }
SITES <- setNames(lapply(c("CM1", "CM2", "CM3", "CM4", "CM5", "CM6", "CM7", "CM8", "CM9", "CM10"), function(s) unname(site_ll(s, SITE_REF_DATE)[1, ])),
                  c("CM1", "CM2", "CM3", "CM4", "CM5", "CM6", "CM7", "CM8", "CM9", "CM10"))
# Sensitivity only (default: none): EMIS_SITE_OVERRIDE="CM2=39.7960265,-104.9552282;CM8=39.81546,-104.94505" replaces site positions,
# e.g. with the ccnd-air.com site table (GetCommunitySites, read 17 Dec 2026), which puts CM2 177 m east of the value above.
local({ ov <- Sys.getenv("EMIS_SITE_OVERRIDE"); if (nzchar(ov)) for (p in strsplit(ov, ";")[[1]]) { kv <- strsplit(p, "=")[[1]]
  SITES[[kv[1]]] <<- as.numeric(strsplit(kv[2], ",")[[1]]); message("site override: ", kv[1], " = ", kv[2]) } })
SITE_LIST <- names(SITES)
BIRCH     <- c(39.82811, -104.93644)                         # CDPHE MT GOAT Adams County Birch Street
ALL_SITES <- c(SITES, list(BIRCH = BIRCH))
# sources: lat, lon, release height (m). Hite polygons from OSM ways 851439381 (main, 52 ha) and 1482663200 (north, 14 ha)
SOURCES <- list(HiteMain  = c(39.8069,  -104.9549,  3),  HiteNorth = c(39.8140, -104.9561, 3),
                HitePoint = c(39.8100,  -104.9556,  3),  Suncor    = c(39.803333, -104.945556, 20),
                P66       = c(39.79668, -104.94236, 5),
                # Owens Corning asphalt plants ~3.5 km W of Hite: CDPHE TAC 2024 H2S 5.44 (Trumbull) and 3.86 t/yr (Denver
                # roofing); NEI 2020 coordinates, stack heights 24 m and 14 m
                Trumbull  = c(39.79130, -104.98950, 24), DenverRoofing = c(39.79137, -104.99530, 14))
HITE_SPLIT <- list(HiteMain = 52/66, HiteNorth = 14/66)
ASPHALT_SPLIT <- list(Trumbull = 5.44/9.30, DenverRoofing = 3.86/9.30)     # split by reported H2S

PPB_PER_UGM3     <- 1/1.19   # H2S at ~83.5 kPa, 15 C (ug/m3 = 1.19 x ppb)
TPY_PER_GS       <- 31.536   # t/yr per g/s
SHORT_TON_T      <- 0.90718474   # metric t per US short ton (NEI and ERG "tpy" are short tons)
# Suncor benzene, reported 2022: ERG, "Colorado Refinery Assessment" (CDPHE APCD, 10 Apr 2026), Table 3-2, p. 3-4: 0.73 tpy
# (2022 NEI, US short tons). Used in metric t/yr everywhere: 0.73 x 0.90718 = 0.662 t/yr (review, 28 Dec 2026).
SUNCOR_BZ_REPORTED_SHORT_TONS <- 0.73
SUNCOR_BZ_REPORTED_TPY <- SUNCOR_BZ_REPORTED_SHORT_TONS*SHORT_TON_T
CCND_GAIN        <- 0.70     # CM4 enhancement gain vs Birch reference (Q4 2025): applies to the original CCND H2S sensors
# Instrument history (Onterris, relayed 18 Dec 2026; data/reference/ccnd_site_history.csv): Teledyne T101 (the same analyser
# model as the Birch reference; no gain correction) at CM1, CM2, CM6, CM7 and CM10 from 1 Jan 2025 and at CM8 from 2 Apr 2025;
# SENSIT RAMP with ENVEA sensors (CCND_GAIN) before that, at CM8 until 2 Apr 2025, and at CM3, CM4, CM5 and CM9 throughout
# (decommissioned Q1 2026). Before 18 Dec 2026 CM8 was treated as T101 from 1 Jan 2025.
T101_SITES <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10")      # sites with a T101 at some time
T101_START <- as.POSIXct("2025-01-01 00:00:00", tz = TZ_MST)     # first T101 installation (CM8: 2025-04-02)
site_instrument <- function(site, t) { if (site == "BIRCH") return(rep("T101", length(t))); site_at(site, t)$instrument }
GAIN_SCHEME <- envpath("EMIS_GAIN_SCHEME", "instrument")   # "instrument" (default) or "uniform" (0.70 everywhere; earlier runs)
site_gain <- function(site, t, scheme = GAIN_SCHEME) {
  if (site == "BIRCH") return(rep(1, length(t)))
  if (scheme == "uniform") return(rep(CCND_GAIN, length(t)))
  ifelse(site_instrument(site, t) == "T101", 1, CCND_GAIN)
}
# Concentration-statistic exclusion (owner's review, 18 Dec 2026; steps 116, 121): CM3 H2S from its restart on 30 Dec 2024 to
# 31 Jan 2025 (daily medians 6-23 ppb, daytime peak, uncorrelated with the network) after reading exactly 0 for most of
# Jun-Nov 2024 and an outage on 24-29 Dec 2024: suspected instrument malfunction pending confirmation from Onterris (step 121:
# probably an artifact, a real local component not ruled out). Excluded in the primary concentration statistics (scripts 40,
# 68, 99, 106, 115, and 116 via the step-106 frame); EMIS_CONC_EXCLUDE=0 gives the January-included sensitivity. The
# emission-estimate scripts are not changed by this switch.
# CM8 20 Feb - 3 Mar 2025 (RAMP period; Onterris: readings high whatever the wind) is excluded the same way.
CONC_EXCLUDE <- list(list(species = "h2s", site = "CM3", from = "2024-12-30 00:00:00", to = "2025-02-01 00:00:00"),
                     list(species = "h2s", site = "CM8", from = "2025-02-20 00:00:00", to = "2025-03-04 00:00:00"))
CONC_EXCLUDE_ON <- envpath("EMIS_CONC_EXCLUDE", "1") == "1"
apply_conc_exclusions <- function(P) {             # P: panel list with $t and species matrices (sites in columns)
  if (!CONC_EXCLUDE_ON) return(P)
  for (x in CONC_EXCLUDE) if (!is.null(P[[x$species]]) && x$site %in% colnames(P[[x$species]])) {
    k <- P$t > as.POSIXct(x$from, tz = TZ_MST) & P$t <= as.POSIXct(x$to, tz = TZ_MST); P[[x$species]][k, x$site] <- NA }
  P }
# Sensitivity switches used only by steps 163-164 (unset = primary analysis; both act inside load_panel() and load_native(), so every
# step that reads the H2S panel sees them, emission estimates included):
#  H2S_AGG_MIN = 10, 20 or 60: replace each site's H2S by clock-aligned block means of that length (5-min steps; a block needs at least
#    half of its values; the mean is given to every 5-min step of the block). Tests the T101 held values (Onterris: the analyser
#    alternates H2S/SO2 about every 10 min and holds the last H2S value while measuring SO2), which make 5-min values dependent.
#  EMIS_EVENT_EXCLUDE = 1: set to missing CM3 30 Dec 2024 - 31 Jan 2025, CM8 20 Feb - 3 Mar 2025 and H2S values of exactly 7.00 ppb at
#    sites while they had RAMP sensors (unexplained events, owner 22 Dec 2026).
H2S_AGG_MIN <- as.integer(envpath("H2S_AGG_MIN", "5")); EVENT_EXCLUDE_ON <- envpath("EMIS_EVENT_EXCLUDE", "0") == "1"
h2s_sensitivity <- function(H, t, agg = H2S_AGG_MIN, excl = EVENT_EXCLUDE_ON) {
  if (excl) { for (x in CONC_EXCLUDE) if (x$species == "h2s" && x$site %in% colnames(H)) {
      k <- t > as.POSIXct(x$from, tz = TZ_MST) & t <= as.POSIXct(x$to, tz = TZ_MST); H[k, x$site] <- NA }
    for (s in intersect(colnames(H), SITE_LIST)) { r <- site_instrument(s, t - 1) == "RAMP" & is.finite(H[, s]) & abs(H[, s] - 7) < 5e-4; H[r, s] <- NA } }
  if (agg > 5) { k <- agg %/% 5; blk <- floor((as.numeric(t) - 1)/(60*agg))
    for (j in seq_len(ncol(H))) { d <- data.table::data.table(b = blk, x = H[, j])[, `:=`(n = sum(is.finite(x)), m = mean(x, na.rm = TRUE)), by = b]
      H[, j] <- ifelse(d$n >= k/2, d$m, NA_real_) } }
  H }
CM8_SPEED_SCALE  <- 1/0.37   # CM8 5-min vector-mean speed -> Birch-equivalent (Q4 2025)
BIRCH_CLOCK_CUT  <- as.POSIXct("2025-10-24 01:45:26", tz = TZ_MST)   # Birch H2S stamps before this are 6 h early
TRANSPORT_MIN_WS <- 0.8      # m/s (regional wind); below = stagnation
CALM_WS_EPS      <- 1e-6     # m/s: a (vector-mean) wind slower than this has no direction; every Gaussian footprint is NA there

src_files <- function() for (f in c("utils_ts","results","gaussian","ccnd_io","ccnd_native","birch_io","wind","validate","detect","invert","multipollutant","hourly")) {
  p <- file.path(REPO, "R", paste0(f, ".R")); if (file.exists(p)) source(p) }
