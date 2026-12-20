# Pages organised by pollutant, facility and question: Overview, Benzene, Methane, Suncor, Metro Water (Hite), Phillips 66,
# Health benchmarks, Descriptive statistics and Methodological questions. Sourced by app.R after its helpers are defined.
# Data: site.rds (prep_site.R) and openair_index.rds + www/openair/ (prep_openair.R).
SITE <- ld("site.rds"); OAI <- ld("openair_index.rds")
K <- if (is.null(SITE)) list() else SITE$K

# Instrument history and concentration exclusions from the pipeline (R/config.R, via prep_site.R): the gain correction
# follows each site's own T101 installation date (CM8: 2 Apr 2025) and excluded periods (CM3 Jan 2025, CM8 start-up) are
# blanked on every page, as in the paper.
if (!is.null(SITE$inst)) gain_vec <- function(s, t) { h <- SITE$inst[site == s]; if (!nrow(h)) return(rep(META$gain, length(t)))
  ins <- h$instrument[findInterval(as.numeric(t), as.numeric(h$from_t))]; ifelse(!is.na(ins) & ins == "T101", 1, META$gain) }
if (!is.null(SITE$excl)) for (i in seq_len(nrow(SITE$excl))) { x <- SITE$excl[i]
  if (!is.null(H[[x$species]]) && x$site %in% colnames(H[[x$species]])) H[[x$species]][H$t > x$from & H$t <= x$to, x$site] <- NA
  if (x$species == "h2s" && x$site %in% colnames(H5$h2s)) H5$h2s[H5$t > x$from & H5$t <= x$to, x$site] <- NA }
kv <- function(...) { x <- K; for (n in c(...)) { if (is.null(x) || is.null(x[[n]])) return(NA_real_); x <- x[[n]] }; x }
f0 <- function(x, d = 0) ifelse(is.na(x), "n/a", formatC(as.numeric(x), format = "f", digits = d, big.mark = ","))
sm <- function(k) if (is.null(SITE)) NULL else SITE$methane[[k]]
goto <- function(label, target) tags$a(href = "#", class = "goto", `data-target` = target, label)
GOTO_JS <- tags$script(HTML("$(document).on('click', 'a.goto', function(e) { e.preventDefault(); Shiny.setInputValue('goto', $(this).data('target'), {priority: 'event'}); window.scrollTo(0, 0); });"))
rgba <- function(hex, a) { v <- col2rgb(hex); sprintf("rgba(%d,%d,%d,%.2f)", v[1], v[2], v[3], a) }
page <- function(...) div(style = "max-width: 1150px;", ...)
step <- function(n, title, ...) card(card_header(tags$b(sprintf("%s. %s", n, title))), card_body(...))
fact <- function(value, label, sub = NULL) value_box(title = label, value = value, if (!is.null(sub)) p(sub), theme = "light")
ul <- function(...) tags$ul(lapply(list(...), tags$li))
WORKING <- note("Working results for manuscripts in preparation, not final values. Numbers on these pages are read from the analysis",
  " outputs (", if (!is.null(SITE)) SITE$numbers_built else "n/a", ").")

# polygons on a mapbox map; several rings in one trace are separated by NA
add_poly <- function(p, lat, lon, name, col, a = 0.25, group = name, show = TRUE, hover = name) add_trace(p, type = "scattermapbox", mode = "lines",
  lat = lat, lon = lon, fill = "toself", fillcolor = rgba(col, a), line = list(color = col, width = 1.5), name = name, legendgroup = group,
  showlegend = show, hovertext = hover, hoverinfo = "text", inherit = FALSE)
rings <- function(d, id, latc = "lat", lonc = "lon") { d <- copy(d); d[, `.id` := get(id)]
  out <- d[, .(lat = c(get(latc), get(latc)[1], NA), lon = c(get(lonc), get(lonc)[1], NA)), by = .id]; out }
closed <- function(d) list(lat = c(d$lat, d$lat[1]), lon = c(d$lon, d$lon[1]))

# ============================== headline numbers ==============================
HITE_H2S <- kv("invert_2024_2025", "hite_2025_transport"); SUN_H2S <- kv("invert_2024_2025", "suncor_2025_transport")
mc <- sm("contrast"); CH4_HITE <- if (!is.null(mc)) mc[variant == "hotspots + WNW masked" & sector == "Hite only"] else NULL
CH4_SUN <- if (!is.null(mc)) mc[variant == "hotspots + WNW masked" & sector == "Suncor only"] else NULL
car <- sm("car"); CAR <- if (!is.null(car)) car[variant == "split, Birch else CM8, min 0.8" & subset == "ethane-free"][1] else NULL
van <- sm("van"); VAN <- if (!is.null(van)) van[variant == "HRRR wind, hotspots + WNW masked" & tracer == "ch4"][1] else NULL
hid <- sm("cm_hidden"); HID1 <- if (!is.null(hid)) hid[geometry == "split" & n_sources == 1] else NULL; HID2 <- if (!is.null(hid)) hid[geometry == "split" & n_sources == 2] else NULL
cmd <- sm("cm_detect")
pd <- sm("fig_panel_d")   # satellite scenes over Hite with no plume (12 EMIT + 1 Tanager in the final run)
N_SC <- if (!is.null(pd) && "scenes" %in% names(pd)) max(pd$scenes) else if (!is.null(cmd)) max(cmd$n_scenes) else NA
P600_6 <- if (!is.null(cmd)) cmd[geometry == "split" & total_kg_hr == 600 & n_sources == 6]$p_at_least_one else NA
BZ <- if (!is.null(SITE$suncor$benzene_rate)) SITE$suncor$benzene_rate[model == "fS"][1] else NULL
CM2H <- if (!is.null(SITE$suncor$cm2_rates)) SITE$suncor$cm2_rates[species == "h2s" & period == "all hours" & H_sun_m == 3][1] else NULL

# ============================== Overview ==============================
overview_ui <- page(
  h3("Three facilities, three pollutants, three blind spots"),
  intro("North Denver and Commerce City host the Suncor refinery, Metro Water Recovery's Robert W. Hite Treatment Facility (the",
    " region's largest wastewater plant) and the Phillips 66 fuel terminal within about 2 km of each other, next to the",
    " Elyria-Swansea, Globeville and Commerce City neighbourhoods. This site brings together community monitors, state",
    " reference and mobile laboratories, refinery fenceline systems, car-based methane surveys and satellite data to ask which",
    " facility emits what, how much, and how well current monitoring can tell."),
  tableOutput("ov_frame"),
  layout_column_wrap(width = 1/4,
    fact(paste0("~", f0(HITE_H2S), " t/yr"), "H2S from Hite (2025)", "Community network inversion; about ten times the 1.9 t/yr reported for the plant's cogeneration"),
    fact(paste0("~", f0(SUN_H2S), " t/yr"), "H2S from Suncor (2025)", "Same inversion; Suncor reports about 2.3 t/yr"),
    fact(if (is.null(CAR)) "n/a" else sprintf("%s-%s kg/h", f0(VAN$Q_tpy / 8.76), f0(CAR$Q_median)), "Methane from Hite",
      "CDPHE vans (2023-25) to car transects (Oct 2025); no facility inventory"),
    fact(if (is.null(BZ)) "n/a" else sprintf("%s t/yr", f0(BZ$Q_suncor_tpy, 2)), "Benzene from Suncor", "From EPA Method 325 fenceline samplers; south tank-farm samplers read twice the rest")),
  card(full_screen = TRUE, card_header("The three facilities and the monitors"), plotlyOutput("ov_map", height = "520px")),
  h4("Where to go"),
  layout_column_wrap(width = 1/3,
    card(card_header("By pollutant"), card_body(ul(goto("Hydrogen sulfide (H2S)", "H2S"), goto("Benzene", "Benzene"), goto("Methane", "Methane")))),
    card(card_header("By facility"), card_body(ul(goto("Suncor refinery: what it reports", "Suncor"), goto("Metro Water Recovery (Hite): processes and biogas plans", "Hite"),
      goto("Phillips 66 terminal: map and story", "P66")))),
    card(card_header("By question"), card_body(ul(goto("How severe are the concentrations?", "Health"), goto("Methodological questions", "Questions"),
      goto("Descriptive statistics of the data", "Descriptive"))))),
  WORKING)

# ============================== Benzene ==============================
# action level and health benchmarks answer different questions (used on the Benzene and Health pages); numbers from step 131
UGM3 <- HTML("&micro;g/m&sup3;")
bz_two_questions <- function(id) { BH <- SITE$benz_health; if (is.null(BH$ccnd) || is.null(BH$deltac)) return(NULL)
  cc <- BH$ccnd[coverage >= 0.75]
  card(card_header("Two different questions: the refinery action level and health benchmarks"), card_body(
    p("EPA's refinery fenceline rule compares the ", tags$em("difference"), " between the highest and lowest Method 325 samplers,",
      " averaged over a rolling year, with an action level of 9 ", UGM3, ". That difference has never come close: the highest",
      " rolling-year value since 2018 is ", sprintf("%.1f ", max(BH$deltac$max_rolling26, na.rm = TRUE)), UGM3,
      ". The action level is a trigger for finding and fixing leaks, not a health limit."),
    p("Health screening asks a different question: how much benzene people breathe over time, from all sources together. At the ",
      nrow(cc), " community monitors with at least 75% of 2025 hours, annual mean benzene was ", sprintf("%.1f to %.1f ", min(cc$mean_ug), max(cc$mean_ug)), UGM3,
      ". Breathed for a lifetime, that corresponds to an extra cancer risk of roughly ", sprintf("%.0f to %.0f", 1e6 * min(cc$risk_low), 1e6 * max(cc$risk_high)),
      " in a million, using EPA's inhalation unit risk (2.2 to 7.8 in a million per ", UGM3, "), above the one-in-a-million level",
      " often used to flag concentrations for a closer look. These measurements include traffic and every other benzene source, so",
      " they cannot be attributed to the refinery alone."),
    p("So a refinery can stay well below its fenceline action level while the surrounding air still warrants health-risk evaluation."),
    tableOutput(paste0(id, "_tab")))) }

benzene_ui <- page(
  h3("Benzene: fenceline monitoring finds a persistent hotspot, but not the equipment behind it"),
  intro("Benzene is a carcinogen found in crude oil, gasoline and refinery streams. Here it is measured four ways: Suncor's EPA",
    " Method 325 passive samplers around the refinery fence (two-week averages since 2018), the open-path fenceline systems at",
    " Suncor and Phillips 66 required by Colorado House Bill 21-1189 (5-minute values since 2024), six CCND community monitors",
    " (2025) and CDPHE's mobile laboratories (2023-2025)."),
  card(full_screen = TRUE, card_header("Benzene around the refinery and terminal"), plotlyOutput("bz_map", height = "560px"),
    note("Method 325 samplers coloured by their 2018-2026 mean (\u00b5g/m\u00b3). Phillips 66 fence paths coloured by the share of 5-min values",
      " above detection. CCND sites coloured by 2025 mean benzene (ppb).")),
  layout_column_wrap(width = 1/2,
    card(card_header("Method 325 samplers by year"), plotlyOutput("bz_m325", height = "360px"),
      note("The four south samplers (FL6, FL7, FL8, FL10) face Suncor's south tank farm, NuStar and Phillips 66.")),
    card(card_header("What the samplers imply for Suncor's emissions"), card_body(
      p(sprintf("A model that explains each sampler's two-week value by sampler and period effects plus Suncor's modelled footprint gives %s t/yr (%s-%s) of benzene from Suncor; shuffled-period placebos give at most %s t/yr. Adding Phillips 66 and Hite as sources leaves Suncor unchanged and gives both zero.",
        f0(BZ$Q_suncor_tpy, 2), f0(BZ$Q_lo, 2), f0(BZ$Q_hi, 2), f0(BZ$shuffled_p95, 2))),
      p("Suncor reports 1.6 t/yr (TRI 2025) and about 2 t/yr (NEI 2023), so the fenceline-based estimate is of the same order as",
        " the inventory but cannot say which tanks or units the benzene comes from: the model has no spatial resolution inside the fence."),
      p("CDPHE's vans measured higher benzene near the south samplers than near the others on about three days in four (median",
        " 0.50 against 0.20 ppb), so the hotspot is not an artefact of the passive samplers.")))),
  card(card_header("Phillips 66 fenceline: benzene detections by month"), plotlyOutput("bz_p66", height = "360px"),
    note("Share of valid 5-min values above the detection limit. Dashed line: August 2025, when tank T201 was taken off the vapor",
      " combustion unit and the analyser software changed. ", goto("More on Phillips 66", "P66"))),
  card(card_header("What the fence samplers cannot see"), card_body(
    p("The Method 325 samplers sit about 1 to 2 m above the ground, so they mostly measure near-ground releases such as tank",
      " and equipment leaks. Hot or tall releases from flares, heaters, the catalytic cracker and other stacks rise above them and",
      " reach the ground farther away, often a kilometre or more downwind. Fenceline-based estimates therefore describe",
      " near-ground sources only, and larger elevated plumes are missed. Suncor's TRI report puts about half of its benzene",
      " (1.10 of 2.17 t in 2024) in stack releases."))),
  bz_two_questions("bzq"),
  card(card_header("Community monitors, 2025"), DTOutput("bz_ccnd"),
    note("Published 1-h means, ppb. Compare with health benchmarks on the ", goto("Health benchmarks", "Health"), " page.")),
  WORKING)

# ============================== Methane ==============================
methane_ui <- page(
  h3("Methane: how we estimated what Hite emits"),
  intro("Methane is a potent greenhouse gas. Wastewater plants emit it from sewers, treatment basins and the anaerobic digesters",
    " that make biogas. Hite has no facility-level methane inventory: it does not report to EPA's Greenhouse Gas Reporting",
    " Program, and its air permits do not quantify methane. We combined five independent approaches. Each has blind spots, so",
    " the point is where they agree."),
  layout_column_wrap(width = 1/3,
    fact(if (is.null(CH4_HITE)) "n/a" else sprintf("+%s ppb", f0(CH4_HITE$ch4_excess_minus_control_ppb)), "Downwind of Hite only",
      if (is.null(CH4_HITE)) NULL else sprintf("%s to %s ppb over control, %d van days", f0(CH4_HITE$lo), f0(CH4_HITE$hi), CH4_HITE$days)),
    fact(if (is.null(CH4_SUN)) "n/a" else sprintf("+%s ppb", f0(CH4_SUN$ch4_excess_minus_control_ppb)), "Downwind of Suncor only",
      if (is.null(CH4_SUN)) NULL else sprintf("%s to %s ppb, %d van days: not distinguishable from control", f0(CH4_SUN$lo), f0(CH4_SUN$hi), CH4_SUN$days)),
    fact("several hundred kg/h", "Hite's methane", "A sustained 200 kg/h is about 1,750 t/yr")),
  navset_card_tab(
    nav_panel("1. Fingerprint",
      intro("Step one asks whether methane separates the two big neighbours at all. Every 5-second reading from CDPHE's vans",
        " (Feb 2023 - Jun 2025) was classed by wind: downwind of Hite only, of Suncor only, of both, or of neither (control,",
        " more than 60 degrees off both). Enhancements are measured above a rolling baseline within each lab-day; known",
        " methane hotspots elsewhere are masked. Bars show the excess over the control with 95% day-block bootstrap intervals."),
      plotlyOutput("mt_contrast", height = "400px"),
      note("Masking variants test whether other methane sources (a hotspot north-west of Hite, an ethane-bearing stretch to the",
        " west-north-west and a rail and river corridor) drive the result. The Hite signal survives all of them; rotating the wind",
        " by 15 degrees either way leaves it at +46 to +49 ppb. The ratio of methane to H2S excess is higher downwind of Hite than",
        " of Suncor, as expected for wastewater.")),
    nav_panel("2. Five estimates",
      intro("Step two turns enhancements into an emission rate. The approaches differ in season, time of day and assumptions,",
        " so their spread is informative, not just noise."),
      plotlyOutput("mt_forest", height = "420px"),
      tableOutput("mt_methods")),
    nav_panel("3. Satellites",
      intro(paste("Imaging spectrometers (EMIT and Tanager, via Carbon Mapper) passed over Hite", N_SC, "times without detecting a plume. That"),
        " sounds like evidence of low emissions, but a satellite detects concentrated plumes, not emissions spread over a 66 ha",
        " plant. We simulated each scene's detection limit for different arrangements of the same total rate."),
      plotlyOutput("mt_sat", height = "420px"),
      tableOutput("mt_hidden"),
      p(sprintf("A single persistent point source above about %s kg/h would very likely (95%%) have been seen; split between the plant's two areas the threshold rises to %s kg/h. Even 600 kg/h spread across six or more sources has only a %s%% chance of being detected in %d satellite scenes, none of which showed a plume.",
        f0(HID1$rate_95pct_chance_kg_hr), f0(HID2$rate_95pct_chance_kg_hr), f0(100 * P600_6), N_SC)),
      note("A non-detection rules out large concentrated sources, not large distributed ones.")),
    nav_panel("4. Inventory gap",
      intro("Step four puts the estimates in context. Hite has no methane record in EPA's Greenhouse Gas Reporting Program or",
        " in state inventories. Per volume treated and per unit of organic load, the measured rates sit within the range found",
        " at other large plants measured by aircraft, tracer and mobile methods."),
      tableOutput("mt_inventory"),
      plotlyOutput("mt_bench", height = "380px"),
      h5("How much digester gas could be escaping?"),
      p("Hite burns its digester gas in a cogeneration plant (EIA-923 plant 10180), about 1,300 kg of methane per hour in 2023-2025.",
        " If every measured kilogram came from the biogas system (an upper bound, since basins and sewers also emit), the measured",
        " rates would correspond to these loss fractions:"),
      tableOutput("mt_loss"),
      note("Recent work (Li et al. 2026, Nature Sustainability) puts the leakage at which biogas recovery stops being a climate",
        " benefit at roughly 2-10%. See ", goto("Metro Water Recovery", "Hite"), " for the plant's switch from cogeneration to renewable natural gas.")),
    nav_panel("Suncor's methane",
      intro("Suncor's HB21-1189 fenceline includes open-path methane. With east winds, the west (downwind) fence reads more",
        " than the east (upwind) fence; with modelled footprints that gives an emission rate. A factor analysis that separates the",
        " refinery's hydrocarbon signature from methane that travels with ammonia (likely from elsewhere) gives a lower bound."),
      tableOutput("mt_suncor"),
      note("Suncor reports greenhouse gases to EPA (GHGRP facility 1007923), mostly carbon dioxide from combustion."))),
  WORKING)

# ============================== Suncor ==============================
suncor_ui <- page(
  h3("Suncor Commerce City refinery: what it reports, and what the monitors see"),
  intro("Suncor's Commerce City refinery processes crude oil in three plants just north of the Phillips 66 and NuStar terminals",
    " and south-east of Hite. It reports to regulators through several channels. This page walks through each one, what it",
    " can tell residents, and how it compares with independent monitoring."),
  step(1, "Permits and excess-emission reports",
    p("The refinery runs under Colorado Title V operating permits (96OPAD120 and related) with continuous emission monitors (CEMS)",
      " on flares, fuel gas and the sulfur recovery unit. When a limit is exceeded, Suncor files an excess-emission report.",
      " The chart counts sulfur-related events: deviations listed in the 2018-2023 quarterly reports, and three-hour periods",
      " with CEMS H2S above 162 ppmv in 2025-2026 (the fuel-gas limit, computed from the public CEMS data)."),
    plotlyOutput("su_events", height = "340px"),
    note("The two sources are counted differently, so compare years within a source, not across them. 2024 is incomplete in both.")),
  step(2, "Monthly reportable-event summaries",
    p("Suncor publishes a summary of each month's 'Tier 3' environmental events. A typical entry (23 May 2025): the Plant 1 main",
      " flare's net heating value fell below the 270 Btu/scf permit floor for about 1.5 hours after operators switched the",
      " supplemental gas valves to manual. Each summary ends by stating that the community monitors within three miles did not",
      " detect levels above acute health guidelines and that the fenceline saw no increase."),
    p("Those statements are consistent with what we find (step 6): reported events leave no measurable mark on H2S at the",
      " nearest community monitor. They do not mean the refinery adds nothing between events.")),
  step(3, "Community notifications",
    p("Suncor sends text and email alerts for flaring, smoke, odor and maintenance (sign up through the refinery's Everbridge",
      " notification page). Since mid-2025 most alerts are about maintenance and start-ups."),
    DTOutput("su_notif")),
  step(4, "Fenceline monitoring (HB21-1189)",
    p("Since October 2024 Suncor runs open-path analysers along its fence (paths A1 to E2), reporting H2S, benzene, methane,",
      " butane and other gases every 5 minutes on a public portal. During the 2026 flaring and maintenance alert windows the",
      " fence showed more butane than on other days (about +12%), but not more benzene or H2S. The open-path benzene readings",
      " scatter by roughly 20 to 40 ppb either side of zero at 5 minutes, so they cannot be compared with health benchmarks",
      " (the acute benzene benchmark is 8.5 ppb); the ", goto("Health benchmarks", "Health"), " page uses the community monitors instead."),
    tableOutput("su_alerts")),
  step(5, "EPA Method 325 benzene",
    p("Federal refinery rules require two-week passive benzene samplers around the fence. The four south samplers have read",
      " above the rest in every period since 2018 (about twice as high). ", goto("See the benzene page", "Benzene"), "."),
    p("The samplers stand about 1 to 2 m above the ground, so they mainly catch near-ground leaks. Larger, elevated plumes from",
      " flares, heaters and stacks pass over them and come down farther away, so the fenceline estimate is a partial (near-ground)",
      " figure, not the refinery's total.")),
  step(6, "What the community monitors see",
    p(sprintf("Using CCND monitor CM2 as a downwind site in north-east winds, Suncor's H2S comes out at %s t/yr (%s-%s), well above what fictitious sources in empty directions produce. The network-wide inversion gives about %s t/yr. Suncor reports about 2.3 t/yr (CDPHE 2024) and 2.6 t/yr (NEI 2023).",
      f0(CM2H$Q_tpy, 1), f0(CM2H$Q_lo, 1), f0(CM2H$Q_hi, 1), f0(SUN_H2S, 1))),
    tableOutput("su_tests"),
    note("Differences are CM2 minus CM8 H2S (ppb) in event hours against other hours of the same months, adjusted for hour and",
      " month, for winds from Suncor (north-east of CM2). Both H2S intervals include zero: reported sulfur events do not raise H2S downwind. Spearman correlations between",
      " hourly flare H2S and CM2's excess are 0.02 to 0.04.")),
  step(7, "Inventories",
    p("What Suncor reports to the state and EPA, against the estimates on this site (metric t/yr)."),
    tableOutput("su_inv"),
    h6("Which processes Suncor's own report puts the emissions in"),
    p("The 2020 National Emissions Inventory is the most recent report that splits Suncor's emissions by process. The table groups",
      " its 250 or so process rows into categories."),
    tableOutput("su_proc"),
    tags$ul(
      tags$li(tags$b("Benzene."), " Almost all of the 0.25 t/yr reported in 2020 sits on one wastewater oil/water separator. No benzene",
        " is listed for tanks, loading, flares or equipment leaks, although those categories carry most of the reported VOC.",
        " Later reports are about eight times higher (2.0 t/yr in NEI 2023, 2.2 t/yr in TRI 2024) but are not split by process."),
      tags$li(tags$b("H2S."), " Two rows only: the catalytic cracker (81%) and valves and flanges (19%). Flares, sulfur recovery and",
        " wastewater, which handle most of the refinery's sulfur, report SO2 but no H2S."),
      tags$li(tags$b("Methane."), " One facility-wide row of 308 t/yr under an unclassified code, with no process detail.")),
    note("Most of these numbers are calculated from emission factors and throughput, not measured at the source, so they show where Suncor",
      " expects its emissions to be, not where they were observed. The fenceline estimates on this site cannot be split by process either,",
      " so we cannot say which process, if any, is under-reported. State (CDPHE) 2024 air-toxics reports give facility totals only.")),
  step(8, "Enforcement",
    p("On 2 July 2024 EPA and CDPHE issued Suncor a Notice of Violation (CAA-08-2024-0010) that followed CDPHE's July 2022",
      " inspection. It alleges violations of federal refinery standards for fuel-gas combustion and flares (NSPS J and Ja), storage",
      " tanks (Kb) and wastewater systems (QQQ), the benzene waste rule (NESHAP FF), the refinery air-toxics rules (MACT CC and",
      " UUU), the refinery's two Title V permits, and two earlier federal consent decrees. A notice of violation states allegations;",
      " it is not a finding.")),
  WORKING)

# ============================== Metro Water (Hite) ==============================
hite_ui <- page(
  h3("Metro Water Recovery: the Robert W. Hite Treatment Facility"),
  intro("Hite treats about 130 million gallons of wastewater a day from roughly 2.2 million people across 805 square miles of the",
    " Denver metro area. It is a publicly owned treatment works, so it is outside EPA's Toxics Release Inventory, and it has no",
    " facility-level methane inventory. Its air permits do not quantify H2S or methane from the open liquid and solids processes."),
  layout_column_wrap(width = 1/2,
    card(full_screen = TRUE, card_header("Process areas (OpenStreetMap)"), plotlyOutput("hi_map", height = "520px"),
      note("Blue: treatment basins. Brown: digesters and tanks. Red points: the centres of the plant's main (52 ha) and north (14 ha) areas used",
        " as H2S and methane sources in the model.")),
    card(card_header("How the plant works"), card_body(
      tags$ol(
        tags$li(tags$b("Preliminary treatment."), " Screens and grit removal at the headworks. Sewage arrives through large",
          " interceptors; the Delgany interceptor and its odor-control site are a known H2S source."),
        tags$li(tags$b("Primary clarifiers."), " Settle solids from raw sewage."),
        tags$li(tags$b("Secondary treatment."), " Aeration basins with activated sludge remove organic matter and nutrients",
          " (biological nitrogen and phosphorus removal). Open basins emit methane and H2S carried in with the sewage."),
        tags$li(tags$b("Tertiary treatment and disinfection"), " before discharge to the South Platte River."),
        tags$li(tags$b("Solids."), " Sludge is thickened and fed to twelve anaerobic digesters, which make biogas (mostly",
          " methane and CO2, with H2S). Digested solids are dewatered and land-applied as biosolids (about 85 dry tons a day,",
          " on Metro's 52,000-acre METROGRO farm and private farms)."),
        tags$li(tags$b("Biogas use."), " Two 3.1-MW gas turbines (combined heat and power since the 1980s, originally",
          " reciprocating engines) burn the biogas, offsetting about 40% of the plant's purchased electricity and heating the",
          " digesters. Phosphorus is recovered as struvite, a fertilizer.")),
      note("Sources: Metro Water Recovery, Resource Recovery and Energy Optimization page; DOE CHP Technical Assistance",
        " Partnership project profile.")))),
  card(card_header("Biogas plans: from cogeneration to renewable natural gas"), card_body(
    p("Metro's capital project PAR 1395 (about $50.7 million, 2021-2026) replaces the combined heat and power system with a",
      " biogas conditioning system that removes CO2 and H2S and injects pipeline-quality renewable natural gas (RNG) into Xcel",
      " Energy's network. Sulfur recovery is being studied as part of the project. First-phase commissioning was planned for",
      " the third quarter of 2026; we have not found public confirmation of the start date."),
    p("Why it matters here:"),
    tags$ul(
      tags$li(tags$b("Methane."), " The switch helps the climate only if leakage stays low. Measured methane at Hite (see ", goto("Methane", "Methane"),
        ") corresponds to between about 6% and 30% of the biogas methane the plant burns, if it all came from the biogas system."),
      tags$li(tags$b("H2S."), " Biogas upgrading strips H2S. Where the tail gas goes (flared, oxidized, vented or recovered) changes the",
        " local H2S and SO2 footprint. The community H2S network runs through the transition and gives a before-and-after record."),
      tags$li(tags$b("Reporting."), " The cogeneration plant reports 1.9 t/yr of H2S to CDPHE (2024). Our network estimate for the whole",
        " site is about ten times that, because the open processes are not inventoried.")),
    note("A follow-up study is planned to measure Hite's methane before and after RNG start-up."))),
  card(card_header("What we estimate for Hite"), tableOutput("hi_tab")),
  WORKING)

# ============================== Phillips 66 ==============================
p66_ui <- page(
  h3("Phillips 66 Denver terminal: what is going on"),
  intro("Phillips 66's Denver Terminal (3960 E 56th Ave) is a fuel terminal, not a refinery. Gasoline, ethanol, jet fuel and",
    " diesel arrive by pipeline, are stored in tanks and are loaded into tanker trucks at a loading rack whose vapors are",
    " burned in a vapor combustion unit. It sits south of Suncor across 56th Avenue, with the NuStar (now Sunoco) terminal in",
    " between. It reports benzene and VOCs but no H2S or methane, and because it is not a refinery it has no Method 325 samplers."),
  layout_sidebar(sidebar = sidebar(width = 280,
      checkboxGroupInput("pp_layers", "Show", c("Fence paths (benzene detection)" = "paths", "Tanks" = "tanks", "Loading rack and vapor combustion unit" = "rack",
        "NuStar terminal" = "nustar", "Suncor fence and south tank farm" = "suncor", "Source-location scan" = "scan"),
        c("paths", "tanks", "rack", "nustar", "suncor")),
      radioButtons("pp_wind", "Wind for the scan", c("CM8" = "CM8", "CM10" = "CM10", "CM6" = "CM6"), "CM8", inline = TRUE),
      note("The scan shows how much better a benzene source placed in each 70 m cell explains the fence detections than",
        " background alone (log-likelihood gain).")),
    card(full_screen = TRUE, plotlyOutput("pp_map", height = "600px"))),
  layout_column_wrap(width = 1/2,
    card(card_header("The story in five points"), card_body(tags$ol(
      tags$li(tags$b("Benzene is detected most on the north fence."), " Paths 4-6, facing NuStar and Suncor, detect benzene in 5-14% of",
        " 5-min values; the south fence (path 2) in under 1%. Detections are mostly at night, when shallow mixing traps",
        " ground-level emissions."),
      tags$li(tags$b("But much of it is Phillips 66's own."), " Pairing the fence data with community-monitor wind, paths 4 and 5",
        " detect benzene 1.5-7.7 times more often when the wind blows from inside the terminal than from NuStar or Suncor, under",
        " every wind record tested."),
      tags$li(tags$b("The loading rack is the likeliest spot."), " A scan of possible source locations peaks 30-60 m from the fuel",
        " loading rack in the north-east parcel, not over the tank farm, though rack and tanks cannot be fully separated."),
      tags$li(tags$b("A step change in August 2025."), " Detections on the north paths jumped from 0-10% to 15-34% of values. In",
        " the same month CDPHE allowed gasoline tank T201 to be taken off the vapor combustion unit, and the analyser software",
        " was updated, so the two cannot be separated."),
      tags$li(tags$b("H2S data are not usable."), " The terminal's H2S detection limits (9-47 ppb) are above almost all community",
        " H2S levels, and the terminal stores no sulfur-bearing product.")))),
    card(card_header("Detection by wind direction"), DTOutput("pp_onsite"),
      note("Share of 5-min values above detection with wind from inside Phillips 66 against wind from NuStar or Suncor; day-block",
        " bootstrap intervals."))),
  layout_column_wrap(width = 1/2,
    card(card_header("Monthly benzene detection by path"), plotlyOutput("pp_month", height = "340px")),
    card(card_header("Reported releases and compliance"), card_body(
      plotlyOutput("pp_tri", height = "220px"),
      ul("Benzene: 0.25 t/yr reported to TRI (2025), against 1.6 t/yr for Suncor. Its permitted benzene potential to emit is 1.7 t/yr.",
        "VOC: 115 t/yr (NEI 2023), about a third of Suncor's.",
        "2022 VOC violation (gasoline stored in uncontrolled distillate tanks, 2021), settled January 2023 for $19,250.",
        "EPA denied a 2025 petition objecting to the T201 permit change (Order VIII-2025-34, May 2026).",
        "No fenceline notification threshold (benzene 18 ppm, H2S 0.36 ppm, 1-h) has been exceeded.")))),
  WORKING)

# ============================== Alerts ==============================
alerts_ui <- page(
  h3("Do the Suncor and Phillips 66 alerts help residents?"),
  intro("Both facilities have ways of telling the public about releases. This page looks at what each alert is, what triggers it,",
    " and whether it lines up with what the community monitors measured."),
  card(card_header("What the alerts are"), card_body(tags$ul(
    tags$li(tags$b("Suncor text and email notifications."), " Sent by the refinery (through Everbridge) before or during flaring, smoke,",
      " odours, start-ups, shutdowns and maintenance. They describe operations, not measured concentrations, and give no",
      " advice on what residents should do. We have 19 of them from June 2025 to December 2026."),
    tags$li(tags$b("Fenceline notification thresholds (Colorado HB21-1189)."), " Both facilities run fenceline analysers and must notify the",
      " public when a 1-hour average crosses a set threshold. At Phillips 66 the thresholds are 18 ppm for benzene, 0.36 ppm for H2S and",
      " 1.3 ppm for hydrogen cyanide. Its notifications page lists none, and every quarterly report states that no threshold was exceeded.",
      " We have not confirmed the values in Suncor's plan."),
    tags$li(tags$b("Suncor monthly event summaries."), " Published after the fact; they describe each reportable event and state that community",
      " monitors showed nothing above acute health guidelines.")))),
  card(card_header("The notification thresholds are far above health benchmarks"), tableOutput("al_thr"),
    note("ppm values converted to ppb (1 ppm = 1,000 ppb). Highest measured values: Phillips 66 fence paths, 5-minute path averages (2024-2026); community",
      " monitors, hourly means with reference-grade analysers (2025). A threshold this high can only be reached in an emergency, so the absence of",
      " notifications says little about everyday air quality.")),
  card(card_header("Suncor's alerts and H2S at the monitors"), card_body(
    p("If the alerts flagged the times when air quality is worst, hours with high H2S would cluster in the two days after an alert.",
      " They do not: the share of high-H2S hours that follow an alert is about what chance alone would give."),
    tableOutput("al_site"),
    p("H2S in the 48 hours after each alert, and how that compares with any other 48 hours at the same monitor (percentile 50 = typical):"),
    tableOutput("al_each")),
    note("CM2 and CM8 (2025) and CDPHE's Birch Street analyser (October 2025 to June 2026), hourly means. Most H2S here comes from the wastewater plant, and the highest",
      " values occur on calm nights, so this does not test whether flaring raises other pollutants. At Suncor's own fence, the 2026 alert windows showed more butane",
      " (about +12%) but not more benzene or H2S (see the ", goto("Suncor page", "Suncor"), ").")),
  card(card_header("What this means"), card_body(tags$ul(
    tags$li("The notifications tell residents about visible or planned operations (flaring, smoke, maintenance). They are not air-quality alerts."),
    tags$li("The highest H2S at the monitors arrives without any alert: nearly all hours above 10 ppb fall outside the two days after a notification."),
    tags$li("The fenceline thresholds sit about 2,100 times above the acute health benchmark for benzene and 12 times above it for H2S, so they have never triggered."),
    tags$li("An alert that served residents would be based on measured concentrations at community monitors, use health-based levels, cover night-time",
      " stagnation, and say what was measured, where, and for how long. This is our reading of the data, not a regulatory finding.")))),
  WORKING)

# ============================== Violations ==============================
violations_ui <- page(
  h3("Violations and enforcement at the three facilities"),
  intro("From EPA's Enforcement and Compliance History Online (ECHO), which combines federal and state records. ECHO shows about five",
    " years of enforcement actions and three years (12 quarters) of compliance status under the Clean Air Act (CAA), Clean Water",
    " Act (CWA), hazardous-waste law (RCRA) and the emergency-reporting laws (EPCRA, CERCLA). A notice of violation states an agency's",
    " allegations; it is not a final finding."),
  card(card_header("Where each facility stands"), tableOutput("vi_status"),
    note("'High priority violation' (air) and 'significant noncompliance' (water) are EPA's labels for the most serious categories. Quarters are out of the last 12.")),
  card(card_header("Notices of violation and warning letters"), DTOutput("vi_notices")),
  card(card_header("Formal enforcement actions and penalties"), tableOutput("vi_actions")),
  card(card_header("Air violations flagged as high priority, and the pollutants involved"), tableOutput("vi_hpv"),
    note("Each row is one high-priority violation record at Suncor; the date is when it was first listed. The pollutant list is ECHO's.")),
  card(card_header("What the main Suncor actions were about"), card_body(tags$ul(
    tags$li(tags$b("July 2024, EPA and CDPHE notice of violation."), " Follows the July 2022 inspection. Alleges violations of the federal standards for fuel-gas",
      " combustion and flares, storage tanks, wastewater systems and benzene waste, the refinery air-toxics rules and both Title V permits."),
    tags$li(tags$b("February 2024, state order, $2.2 million."), " A CDPHE compliance order covering air-permit and emission-limit violations."),
    tags$li(tags$b("August 2023, EPA settlements."), " Chemical accident prevention (risk management program), late reporting of a hazardous release and emergency",
      " release notification, with a $240,000 community project."),
    tags$li(tags$b("Water."), " Repeated state warning letters under the refinery's discharge permit (CO0001147), which covers releases to Sand Creek.")),
    p("Phillips 66: a 2023 state order ($19,250) for gasoline stored in uncontrolled distillate tanks in 2021. Metro Water Recovery (Hite): no air violations on record; its Clean Water Act status shows violations in 8 of the last 12 quarters, none in the most serious category. ", textOutput("vi_missing", inline = TRUE)))),
  WORKING)

# ============================== Health benchmarks ==============================
health_ui <- page(
  h3("How severe are the concentrations?"),
  intro("Health benchmarks are concentrations below which no harm is expected for a given exposure time. Exceeding one does not",
    " mean people will be harmed; it means the exposure deserves attention. Different agencies set different values, and",
    " several H2S values are based on odor rather than health. We compare each benchmark with the matching average: hourly",
    " values with 1-hour benchmarks, daily means with 1-14-day values, monthly means with intermediate values and annual means",
    " with chronic values. This is a screening comparison, not a health risk assessment."),
  layout_sidebar(sidebar = sidebar(width = 280,
      radioButtons("hb_sp", "Pollutant", c("Hydrogen sulfide (H2S)" = "h2s", "Benzene" = "benz", "Toluene" = "tol"), "h2s"),
      selectInput("hb_year", "Year", as.character(2025:2022), "2025"),
      checkboxInput("hb_gain", "Correct H2S for sensor gain", TRUE),
      note("CCND published 1-h means. BTEX are measured only in 2025, at six sites. Birch Street (CDPHE reference) is included for",
        " H2S from October 2025.")),
    card(full_screen = TRUE, card_header("Benchmarks"), DTOutput("hb_bench")),
    card(full_screen = TRUE, card_header("Each site against each benchmark"), plotlyOutput("hb_plot", height = "520px"),
      note("Each cell: the highest hourly, daily or monthly mean in the year (or the annual mean, for chronic benchmarks) divided",
        " by the benchmark. Red cells (above 1) mean the benchmark was exceeded at least once, or on average for chronic values (annual means only where at least 75% of the year's hours have data).",
        " CM3, CM4, CM5 and CM9 kept the original low-cost sensors, which are less reliable at high concentrations. H2S uses hourly means of the 5-min data, as in the paper; where a site switched to a T101 analyser during the year (CM8, 2 Apr 2025) only the T101 hours are shown.")),
    card(card_header("How often each benchmark was exceeded (periods above / periods with data)"), DTOutput("hb_tab"))),
  card(card_header("Short, high peaks"), card_body(
    p(sprintf("CDPHE's night surveys recorded H2S peaks of %s ppb (8 Jun 2026) and %s ppb (24 Aug 2026) beside the plant and the Delgany interceptor. These are one-second readings, so they are not directly comparable with 1-hour benchmarks, but sustained readings above 100 ppb lasted tens of minutes on those nights.",
      f0(kv("night_mobile", "jun8_h2s_max")), f0(kv("night_mobile", "aug24_h2s_max")))),
    p("H2S's smell is noticeable to most people at a few ppb. Repeated odor episodes are themselves linked to headaches, nausea",
      " and poorer sleep and quality of life, even where toxicological benchmarks are not exceeded."))),
  bz_two_questions("hbq"),
  card(card_header("Methane"), card_body(p("Methane has no health benchmark at outdoor levels (background is about 2,000 ppb; the",
    " flammable range starts at 5%, 50 million ppb). It matters here for the climate and as a marker of wastewater and gas leaks."))),
  WORKING)

# ============================== Descriptive statistics ==============================
OA_TYPES <- c("Polar plot: mean by wind speed and direction" = "polar", "Polar plot: chance of a high value (CPF, 90th percentile)" = "cpf",
  "Time variation: hour, weekday and month" = "timevar", "Trend level: month by hour" = "trendlevel", "Calendar of daily means" = "calendar",
  "Long-term trend (Theil-Sen)" = "theilsen")
OA_SP <- c("H2S" = "h2s", "Benzene" = "benz", "Toluene" = "tol", "SO2" = "so2", "NO2" = "no2", "CO" = "co", "tVOC" = "tvoc")
descriptive_ui <- page(
  h3("Descriptive statistics"),
  intro("Plots in the style of the openair package, made with openair from the CCND community monitors' published 1-hour means",
    " (Aug 2021 - Dec 2025) and CDPHE's Birch Street analyser (Oct 2025 - Jun 2026). Polar plots use the regional transport wind",
    " (CM8 vane, speed scaled to Birch), except Birch, which uses its own wind; a bright area shows the wind speed and direction",
    " that bring high concentrations. H2S from the original low-cost sensors is divided by 0.70 (their measured gain) so that",
    " the switch to Teledyne T101 analysers in 2025 does not show up as a trend."),
  layout_sidebar(sidebar = sidebar(width = 300,
      selectInput("oa_type", "Plot", OA_TYPES, "polar"),
      selectInput("oa_sp", "Pollutant", OA_SP, "h2s"),
      selectInput("oa_site", "Site", c(paste0("CM", 1:10), "BIRCH"), "CM8"),
      uiOutput("oa_period_ui"),
      note("Interactive versions of several of these are under ", goto("Patterns", "Patterns"), " and ", goto("Time series", "Time series"), ".")),
    card(full_screen = TRUE, uiOutput("oa_img"))),
  card(card_header("Long-term trends at every site (Theil-Sen slope of deseasonalised monthly means, units per year)"), DTOutput("oa_trends"),
    note("Asterisks in the figures mark significance (* p < 0.05, ** p < 0.01, *** p < 0.001). Most sites show H2S rising",
      " over 2021-2025, including the four that kept their original sensors (CM3, CM4, CM5, CM9, decommissioned in 2026).",
      " Low-cost sensors can drift, and the record has gaps and instrument changes, so treat these slopes as descriptive,",
      " not as a measured change in emissions.")),
  card(card_header("Summary by site and year"), DTOutput("oa_summary")),
  WORKING)

# ============================== Methodological questions ==============================
# leading plain strings form the answer; the links (and separators) after them go on a "Go to" line
Q <- function(q, ...) { x <- list(...); k <- which(!vapply(x, is.character, TRUE))[1]; if (is.na(k)) k <- length(x) + 1
  card(card_header(tags$b(q)), card_body(p(paste0(unlist(x[seq_len(k - 1)]), collapse = "")), if (k <= length(x)) do.call(p, c(list("Go to: "), x[k:length(x)])))) }
questions_ui <- page(
  h3("Methodological questions"),
  intro("The study is as much about how to monitor industrial emissions as about the numbers. Each pollutant exposes a different",
    " blind spot."),
  Q("Which facility does a plume come from?",
    "Wind direction alone often cannot tell: Hite and Suncor are about 50 degrees apart as seen from the nearest monitor, and most of",
    " the highest H2S occurs in calm, variable air at night, when no direction is meaningful. We use a network of monitors, chemistry",
    " (methane, benzene and sulfur compounds travel with different sources) and dispersion models, and leave calm-air burden unattributed.",
    goto("Plumes", "Plumes"), " \u00b7 ", goto("Sources & emissions", "Sources")),
  Q("Can short mobile measurements give an annual emission rate?",
    "Selecting the highest plume peaks from a few drives inflates the rate. Four peaks once implied 1,036 t/yr of H2S from Hite;",
    " simulations with a known source reproduce that gap. Keeping all passes, including those with no plume, removes most of the bias.",
    goto("H2S: mobile peaks", "H2S")),
  Q("When should we monitor?",
    "Routine CDPHE drives were all between 7 am and 5 pm, but most H2S burden from Hite arrives at night. Night surveys found",
    " concentrations in the hundreds of ppb that daytime work missed.", goto("H2S: monitoring design", "H2S"), " \u00b7 ", goto("Descriptive statistics", "Descriptive")),
  Q("Are low-cost sensors good enough?",
    "Not for emission estimates: the original CCND sensors read about 70% of true plumes and their estimates swing widely with",
    " the background method. The reference-grade analysers installed in 2025 give stable results.", goto("H2S: estimate", "H2S")),
  Q("Which dispersion model should we trust?",
    "AERMOD and a Gaussian plume model each recover their own simulated truth but disagree when crossed; night-time stability is",
    " the main reason. We report both and use meteorology to judge which night-time assumption is supported.", goto("How the model works", "Model")),
  Q("Can satellites see wastewater methane?",
    paste("Only when it is concentrated.", N_SC, "satellite scenes without a plume rule out a single large point source but not several hundred kg/h"),
    " spread over the plant.", goto("Methane: satellites", "Methane")),
  Q("Do fenceline monitors identify the equipment responsible?",
    "They find persistent hotspots (Suncor's south samplers, Phillips 66's north fence) but not which tank, rack or unit.",
    " Short open paths also have high detection limits for H2S.", goto("Benzene", "Benzene"), " \u00b7 ", goto("Phillips 66", "P66")),
  Q("Do reported refinery events show up in community air?",
    "Not measurably for H2S at the nearest monitor; routine, unreported emissions dominate what residents breathe.", goto("Suncor", "Suncor")),
  WORKING)

# ============================== server ==============================
site_server <- function(input, output, session) {
  # ---------- alerts ----------
  output$al_thr <- renderTable({
    data.table(Pollutant = c("Benzene", "Hydrogen sulfide"), `Notification threshold, 1-hour (ppb)` = c("18,000", "360"),
      `Acute health benchmark, 1-hour (ppb)` = c("8.5 (OEHHA)", "30 (OEHHA)"), `Threshold / benchmark` = c("about 2,100 times", "12 times"),
      `Highest measured` = c("165 ppb on a Phillips 66 fence path (under 1% of the threshold)", "84 ppb at community monitor CM8 (under a quarter of the threshold)")) }, width = "100%")
  output$al_site <- renderTable({ a <- SITE$alerts$per_site; req(a); pc <- function(x) ifelse(is.na(x), "none", sprintf("%.0f%%", 100 * x))
    a[, .(Monitor = site, Period = paste(from, "to", to), Alerts = alerts_in_period, `Share of all hours within 48 h after an alert` = pc(share_hours_after_alert),
      `Hours above 10 ppb` = hours_gt10, `...of which after an alert` = pc(share_gt10_after_alert), `Hours above 30 ppb` = hours_gt30, `...of which after an alert ` = pc(share_gt30_after_alert))] }, width = "100%")
  output$al_each <- renderTable({ a <- SITE$alerts$each; req(a)
    a[order(-as.numeric(as.POSIXct(sent))), .(`Alert sent` = sent, About = gsub("_", ", ", type), Monitor = site, `Highest hourly H2S in next 48 h (ppb)` = sprintf("%.1f", max_48h), Percentile = sprintf("%.0f", percentile))] }, width = "90%")
  # ---------- violations ----------
  CPL <- SITE$compliance; LAWN <- c(CAA = "Air (CAA)", CWA = "Water (CWA)", RCRA = "Hazardous waste (RCRA)", EPCRA = "Emergency reporting (EPCRA)", CERCLA = "Release reporting (CERCLA)")
  lawn <- function(x) ifelse(x %in% names(LAWN), LAWN[x], x); dol <- function(x) ifelse(is.na(x) | x == 0, "", paste0("$", formatC(x, format = "d", big.mark = ",")))
  bl <- function(x) ifelse(is.na(x), "", as.character(x))
  output$vi_status <- renderTable({ d <- CPL$status; req(d)
    d[, .(Facility = facility, Law = lawn(law), `Current status` = bl(current_status), `Quarters in noncompliance` = bl(quarters_in_noncompliance),
      `...in the most serious category` = bl(quarters_in_significant_noncompliance), `Inspections (5 yr)` = bl(inspections_5yr), `Informal actions (5 yr)` = bl(informal_actions_5yr),
      `Formal actions (5 yr)` = bl(formal_actions_5yr), `Penalties (5 yr)` = dol(penalties))] }, width = "100%")
  output$vi_notices <- renderDT({ d <- CPL$notices; req(d); d <- copy(d)[, dt := as.Date(date, "%m/%d/%Y")][order(-dt)]
    DT_(d[, .(Facility = facility, Date = format(dt), Law = lawn(law), Type = sub("^Base Program - ", "", type), Agency = agency, `Permit or source id` = permit_id)], n = 12) })
  output$vi_actions <- renderTable({ d <- CPL$actions; req(d); d <- copy(d)[, dt := as.Date(date, "%m/%d/%Y")][order(-dt)]
    d[, .(Facility = facility, Date = format(dt), Law = lawn(law), `What it concerns` = bl(what), Agency = agency, Penalty = dol(penalty), `Community project` = dol(supplemental_project), `Case id` = case_id)] }, width = "100%")
  output$vi_hpv <- renderTable({ d <- CPL$hpv; req(d); d <- copy(d)[, dt := as.Date(first_listed, "%m/%d/%Y")][order(-dt)]
    cl <- function(x) { x <- gsub("VOLATILE ORGANIC COMPOUNDS \\(VOCS\\)", "VOCs", x); x <- gsub("VISIBLE EMISSIONS", "visible emissions", x); x <- gsub("NITROGEN OXIDES", "nitrogen oxides", x)
      gsub("(^|, )(ADMIN|OTHER|FACIL)", "", x) }
    d[, .(Facility = facility, `First listed` = format(dt), Pollutants = sub("^, ", "", cl(pollutants)))] }, width = "100%")
  output$vi_missing <- renderText({ req(CPL$status); m <- setdiff(c("Metro Water Recovery (Hite)", "Phillips 66 Denver terminal"), unique(CPL$status$facility))
    if (length(m)) paste0(" ECHO records for ", paste(m, collapse = " and "), " have not been added yet.") else "" })
  # ---------- benzene: action level vs health (both pages) ----------
  for (id in c("bzq", "hbq")) local({ id <- id
    output[[paste0(id, "_tab")]] <- renderTable({ d <- SITE$benz_health$ccnd; req(d); d <- copy(d)[order(-mean_ug)]
      d <- d[, .(Site = site, Year = as.integer(year), cov = sprintf("%.0f%%", 100 * coverage), m = sprintf("%.2f", mean_ug),
        risk = sprintf("%.0f-%.0f", 1e6 * risk_low, 1e6 * risk_high), acute = as.integer(hours_gt_acute_rel))]
      setnames(d, c("cov", "m", "risk", "acute"), c("Hours with data", "Annual mean (&micro;g/m&sup3;)", "Extra lifetime cancer risk (per million)", "Hours above acute benchmark (8.5 ppb)")); d
    }, width = "90%", sanitize.colnames.function = identity)
  })
  observeEvent(input$goto, nav_select("main", input$goto))
  S <- SITE
  # ---------- overview ----------
  output$ov_frame <- renderTable(data.table(Pollutant = c("H2S", "Benzene", "Methane"),
    `Main source here` = c("Hite (wastewater), with Suncor", "Suncor and the fuel terminals", "Hite"),
    `Blind spot` = c("Community monitors capture extreme concentrations during calm, variable conditions that undermine attribution",
      "Fenceline monitoring identifies persistent hotspots, but equipment-level attribution remains uncertain",
      "Substantial distributed emissions can go undetected by satellites and are absent from facility inventories")), striped = TRUE, width = "100%")
  output$ov_map <- renderPlotly({
    p <- plot_ly()
    if (!is.null(S$geo$suncor_fence)) { g <- closed(S$geo$suncor_fence); p <- add_poly(p, g$lat, g$lon, "Suncor fence", "#2166ac", 0.15) }
    ha <- S$geo$hite_areas; if (!is.null(ha)) { r <- rings(ha[kind == "plant_boundary"], "osm_way_id"); p <- add_poly(p, r$lat, r$lon, "Hite plant", "#b2182b", 0.12) }
    pp <- S$geo$p66_sources; if (!is.null(pp)) { a <- pp[source == "P66_TANKS_AREA"]; p <- add_poly(p, c(a$lat_min, a$lat_max, a$lat_max, a$lat_min, a$lat_min), c(a$lon_min, a$lon_min, a$lon_max, a$lon_max, a$lon_min), "Phillips 66 tank area", "#1a9850", 0.2) }
    if (!is.null(S$geo$nustar)) { g <- closed(S$geo$nustar); p <- add_poly(p, g$lat, g$lon, "NuStar terminal", "#7b3294", 0.15) }
    p <- p |> add_trace(data = SITES, type = "scattermapbox", mode = "markers+text", lat = ~lat, lon = ~lon, text = ~site, textposition = "top right",
      marker = list(size = 11, color = "#333333"), name = "Monitors (CCND, Birch)", hovertext = ~paste0(site, ": ", instrument), hoverinfo = "text", inherit = FALSE)
    base_map(p, 12.6, list(lat = 39.807, lon = -104.945))
  })
  # ---------- benzene ----------
  output$bz_map <- renderPlotly({
    p <- plot_ly(); g <- S$geo
    if (!is.null(g$suncor_fence)) { x <- closed(g$suncor_fence); p <- add_poly(p, x$lat, x$lon, "Suncor fence", "#2166ac", 0.08) }
    if (!is.null(g$suncor_tanks)) { r <- rings(g$suncor_tanks[grepl("^in_", cluster)], "cluster"); p <- add_poly(p, r$lat, r$lon, "Suncor south tank farm (OSM)", "#4393c3", 0.25) }
    if (!is.null(g$nustar)) { x <- closed(g$nustar); p <- add_poly(p, x$lat, x$lon, "NuStar terminal", "#7b3294", 0.15) }
    ps <- S$p66$summary; pth <- g$p66_paths
    if (!is.null(pth) && !is.null(ps)) { b <- ps[compound == "Benzene"]; pth <- merge(pth, b[, .(path, pct_detect)], by = "path")
      pal <- colorRampPalette(c("#fee5d9", "#a50f15"))(100)
      for (i in seq_len(nrow(pth))) { cc <- pal[pmin(100, pmax(1, round(pth$pct_detect[i] / 15 * 100)))]
        p <- add_trace(p, type = "scattermapbox", mode = "lines", lat = c(pth$analyzer_lat[i], pth$reflector_lat[i]), lon = c(pth$analyzer_lon[i], pth$reflector_lon[i]),
          line = list(color = cc, width = 6), name = "Phillips 66 fence paths", legendgroup = "p66p", showlegend = i == 1,
          hovertext = sprintf("Phillips 66 path %d (%s): benzene above detection in %.1f%% of 5-min values", pth$path[i], pth$description[i], pth$pct_detect[i]), hoverinfo = "text", inherit = FALSE) } }
    m <- g$m325; if (!is.null(m)) p <- add_trace(p, data = m, type = "scattermapbox", mode = "markers+text", lat = ~lat, lon = ~lon, text = ~sampler, textposition = "top right",
      marker = list(size = 13, color = ~mean_2018_2026_ugm3, colorscale = "YlOrRd", reversescale = TRUE, cmin = 1, cmax = 3, showscale = TRUE, colorbar = list(title = "M325 \u00b5g/m\u00b3", len = 0.4, y = 0.8)),
      name = "Method 325 samplers", hovertext = ~sprintf("%s: %.2f \u00b5g/m\u00b3 (2018-2026 mean), %.2f (2024-25)", sampler, mean_2018_2026_ugm3, mean_2024_2025_ugm3), hoverinfo = "text", inherit = FALSE)
    if (!is.null(H$benz)) { mb <- colMeans(H$benz[format(H$t, "%Y", tz = TZ) == "2025", , drop = FALSE], na.rm = TRUE); mb <- mb[is.finite(mb)]
      d <- merge(SITES, data.table(site = names(mb), bz = mb), by = "site")
      p <- add_trace(p, data = d, type = "scattermapbox", mode = "markers+text", lat = ~lat, lon = ~lon, text = ~site, textposition = "bottom right",
        marker = list(size = 16, color = "#000000"), name = "CCND monitors with benzene", hovertext = ~sprintf("%s: 2025 mean benzene %.2f ppb", site, bz), hoverinfo = "text", inherit = FALSE) }
    base_map(p, 13.3, list(lat = 39.801, lon = -104.944))
  })
  output$bz_m325 <- renderPlotly({ m <- S$suncor$m325_year; req(m)
    d <- melt(m, id.vars = c("SamplerName", "south_high"), variable.name = "year", value.name = "ugm3")[, year := as.integer(as.character(year))]
    d <- d[, .(ugm3 = mean(ugm3, na.rm = TRUE)), by = .(grp = ifelse(south_high, "South four (FL6, 7, 8, 10)", "Other samplers"), year)]
    plot_ly(d, x = ~year, y = ~ugm3, color = ~grp, colors = c("#636363", "#cb181d"), type = "scatter", mode = "lines+markers") |>
      layout(yaxis = list(title = "Mean benzene (\u00b5g/m\u00b3)", rangemode = "tozero"), xaxis = list(title = ""), legend = list(orientation = "h"))
  })
  output$bz_p66 <- renderPlotly({ m <- S$p66$monthly; req(m); m <- copy(m)[, date := as.Date(paste0(mon, "-01"))]
    plot_ly(m, x = ~date, y = ~pct_detect, color = ~factor(path), type = "scatter", mode = "lines") |>
      layout(yaxis = list(title = "% of 5-min values above detection"), xaxis = list(title = ""), legend = list(title = list(text = "Path")),
        shapes = list(list(type = "line", x0 = as.Date("2025-08-01"), x1 = as.Date("2025-08-01"), y0 = 0, y1 = 1, yref = "paper", line = list(dash = "dash", color = "grey"))))
  })
  output$bz_ccnd <- renderDT({ req(H$benz); i <- format(H$t, "%Y", tz = TZ) == "2025"
    d <- rbindlist(lapply(colnames(H$benz), function(s) { v <- H$benz[i, s]; v <- v[is.finite(v)]; if (length(v) < 500) return(NULL)
      data.table(site = s, hours = length(v), mean = mean(v), median = median(v), p95 = quantile(v, 0.95), max_1h = max(v)) }))
    DT_(sig(d))
  })
  # ---------- methane ----------
  output$mt_contrast <- renderPlotly({ d <- sm("contrast"); req(d); d <- d[sector != "control"]
    plot_ly(d, x = ~sector, y = ~ch4_excess_minus_control_ppb, color = ~variant, type = "bar",
      error_y = ~list(type = "data", symmetric = FALSE, array = hi - ch4_excess_minus_control_ppb, arrayminus = ch4_excess_minus_control_ppb - lo),
      hovertext = ~sprintf("%s, %s: %+.0f ppb (%.0f to %.0f), %d days", sector, variant, ch4_excess_minus_control_ppb, lo, hi, days), hoverinfo = "text") |>
      layout(barmode = "group", yaxis = list(title = "CH4 excess over control (ppb)"), xaxis = list(title = ""), legend = list(orientation = "h", y = -0.2))
  })
  est_tab <- reactive({
    imp <- sm("implied"); bu <- sm("bottom_up")
    rows <- list(
      if (!is.null(CAR)) data.table(method = "Car transects (LI-COR, Oct 2025)", lo = CAR$Q_min, mid = CAR$Q_median, hi = CAR$Q_max,
        how = "Crosswind integral of methane across the plume on 3 ethane-free drives, with Birch Street or CM8 wind; median and range"),
      if (!is.null(VAN)) data.table(method = "CDPHE mobile labs (2023-2025)", lo = VAN$lo / 8.76, mid = VAN$Q_tpy / 8.76, hi = VAN$hi / 8.76,
        how = "Mean excess on the Hite axis minus control over 40 daytime van days, divided by a Gaussian plume footprint; day-block 95% interval"),
      if (!is.null(bu)) data.table(method = "Bottom-up: measured US plant factors", lo = bu[grepl("^B\\.", route)]$low, mid = bu[grepl("^B\\.", route)]$central, hi = bu[grepl("^B\\.", route)]$high,
        how = "Hite's organic load (BOD) times whole-plant emission factors measured at other US plants (median, 10th-90th percentile)"),
      if (!is.null(bu)) data.table(method = "Bottom-up: inventory liquid train + digester gas loss", lo = bu[grepl("^A \\+ C", route)]$low, mid = bu[grepl("^A \\+ C", route)]$central, hi = bu[grepl("^A \\+ C", route)]$high,
        how = "IPCC Tier 1 for the treatment basins plus measured digester gas losses applied to the plant's metered biogas"),
      if (!is.null(imp)) data.table(method = "Aircraft inversion (Hite + Suncor, summer 2024)", lo = NA_real_, mid = imp[grepl("Aircraft", estimate)]$kg_hr, hi = NA_real_,
        how = "Regional aircraft survey; one grid cell holds both facilities, so this is a combined order of magnitude"),
      if (!is.null(HID1)) data.table(method = sprintf("Satellites (%d scenes, no plume)", N_SC), lo = NA_real_, mid = NA_real_, hi = HID1$rate_95pct_chance_kg_hr,
        how = "No detection: rules out a single persistent point source above this rate (95%); says little about distributed sources"))
    rbindlist(rows, fill = TRUE)
  })
  output$mt_forest <- renderPlotly({ d <- est_tab(); req(nrow(d)); d[, method := factor(method, levels = rev(method))]
    p <- plot_ly(d, y = ~method) |>
      add_segments(x = ~lo, xend = ~hi, yend = ~method, line = list(color = "#9ecae1", width = 8), name = "range", showlegend = FALSE) |>
      add_markers(x = ~mid, marker = list(size = 13, color = "#08519c"), name = "central", showlegend = FALSE,
        hovertext = ~sprintf("%s: %s kg/h (%s-%s)", method, f0(mid), f0(lo), f0(hi)), hoverinfo = "text")
    sat <- d[grepl("Carbon Mapper", method)]
    if (nrow(sat)) p <- add_markers(p, data = sat, x = ~hi, y = ~method, marker = list(symbol = "triangle-left", size = 15, color = "#cb181d"), showlegend = FALSE,
      hovertext = ~sprintf("Single point source above %s kg/h would very likely have been detected", f0(hi)), hoverinfo = "text")
    layout(p, xaxis = list(title = "Methane emission rate (kg/h)", range = c(0, 1000)), yaxis = list(title = ""), margin = list(l = 10))
  })
  output$mt_methods <- renderTable({ d <- est_tab(); d[, .(Method = method, `Central (kg/h)` = f0(mid), `Range (kg/h)` = ifelse(is.na(lo) & is.na(hi), "", sprintf("%s-%s", f0(lo), f0(hi))), `How` = how)] }, width = "100%", na = "")
  output$mt_sat <- renderPlotly({ d <- sm("cm_detect"); req(d); d <- d[geometry == "split"]
    plot_ly(d, x = ~total_kg_hr, y = ~p_at_least_one, color = ~arrangement, type = "scatter", mode = "lines+markers",
      hovertext = ~sprintf("%s kg/h as %s: %.0f%% chance of at least one detection", total_kg_hr, arrangement, 100 * p_at_least_one), hoverinfo = "text") |>
      layout(xaxis = list(title = "Total methane from Hite (kg/h)"), yaxis = list(title = sprintf("Chance of at least one detection in %d scenes", N_SC), tickformat = ".0%"),
        legend = list(title = list(text = "How the total is split")))
  })
  output$mt_hidden <- renderTable({ d <- sm("cm_hidden"); req(d); d[geometry == "split", .(`Sources` = n_sources, Arrangement = arrangement,
    `50% chance of detection (kg/h)` = f0(rate_50pct_chance_kg_hr), `95% chance (kg/h)` = f0(rate_95pct_chance_kg_hr))] }, width = "100%")
  output$mt_inventory <- renderTable({ d <- sm("inventory"); req(d); d[, .(Item = item, Value = value, Scope = scope)] }, width = "100%")
  output$mt_bench <- renderPlotly({ d <- sm("benchmark"); req(d); d <- copy(d)[, mid := (ch4_kgh_low + ch4_kgh_high) / 2][order(mid)]
    d[, plant := factor(plant, levels = plant)]
    plot_ly(d, y = ~plant) |> add_segments(x = ~ch4_kgh_low, xend = ~ch4_kgh_high, yend = ~plant, line = list(width = 8, color = ~ifelse(hite, "#cb181d", "#9e9ac8")), showlegend = FALSE) |>
      add_markers(x = ~mid, marker = list(size = 9, color = ~ifelse(hite, "#67000d", "#54278f")), showlegend = FALSE,
        hovertext = ~sprintf("%s (%s, %s): %s-%s kg/h", plant, country, method, f0(ch4_kgh_low), f0(ch4_kgh_high)), hoverinfo = "text") |>
      layout(xaxis = list(title = "Methane (kg/h)"), yaxis = list(title = ""), margin = list(l = 10))
  })
  output$mt_loss <- renderTable({ b <- kv("methane_benchmark"); req(is.list(b))
    data.table(Estimate = c("Car transects (Oct 2025)", "CDPHE mobile labs", "Bottom-up"),
      `Loss fraction (share of biogas methane)` = c(sprintf("%.0f%%", 100 * b$loss_car_eia), sprintf("%.0f-%.0f%%", 100 * b$loss_cdphe_eia[1], 100 * b$loss_cdphe_eia[2]),
        sprintf("%.0f-%.0f%%", 100 * b$loss_bottomup_eia[1], 100 * b$loss_bottomup_eia[2]))) }, width = "60%")
  output$mt_suncor <- renderTable({ d <- sm("suncor_fence"); req(d); d[, .(Case = case, Hours = period, `CH4 contrast (ppb)` = sprintf("%.1f (%.1f-%.1f)", dCH4_ppb, dCH4_lo, dCH4_hi),
    `Suncor CH4 (t/yr)` = sprintf("%s (%s-%s)", f0(Q_suncor_tpy), f0(Q_lo), f0(Q_hi)), `kg/h` = f0(Q_suncor_tpy / 8.76, 1))] }, width = "100%")
  # ---------- Suncor ----------
  output$su_events <- renderPlotly({ e <- S$suncor_events; req(e); e <- e[, .(N = sum(N)), by = .(year, source, unit_group)]
    plot_ly(e, x = ~year, y = ~N, color = ~unit_group, type = "bar") |>
      layout(barmode = "stack", yaxis = list(title = "Events"), xaxis = list(title = "", dtick = 1), legend = list(orientation = "h", y = -0.2),
        annotations = list(list(x = 2020.5, y = 1.05, xref = "x", yref = "paper", text = "Quarterly excess-emission reports", showarrow = FALSE),
                           list(x = 2025.5, y = 1.05, xref = "x", yref = "paper", text = "CEMS 3-h H2S > 162 ppmv", showarrow = FALSE)))
  })
  output$su_notif <- renderDT({ n <- S$suncor$notifications; req(n); DT_(n[, .(Sent = paste(sent_local, tz), Type = gsub("_", ", ", type), Text = text_start)], n = 6) })
  output$su_alerts <- renderTable({ a <- S$suncor$flaring_alerts; req(a)
    gl <- c(but = "Butane", prop = "Propane", tol = "Toluene", bz = "Benzene", benz = "Benzene", h2s = "H2S", ch4 = "Methane", co = "CO")
    a[is.finite(alert_minus_other), .(Gas = ifelse(gas %in% names(gl), gl[gas], gas), `Alert windows minus other days (ppb)` = sprintf("%+.1f (%.1f to %.1f)", alert_minus_other, lo, hi),
      `Relative` = ifelse(is.finite(pct), sprintf("%+.0f%%", pct), ""))] }, width = "70%")
  output$su_tests <- renderTable({ e <- S$suncor$events_vs_cm2; req(e); e <- e[grepl("^Suncor", sector)]
    e[, .(Comparison = paste0(ifelse(grepl("flare", sector), "Flare events only: ", "All reported sulfur events: "), ifelse(var == "dH2S", "H2S", "SO2")), `Event hours` = event_h, `Event days` = event_days,
    `Adjusted difference (ppb)` = sprintf("%+.2f (%.2f to %.2f)", diff_adj, lo, hi))] }, width = "80%")
  output$su_proc <- renderTable({ b <- S$suncor$by_process; req(b)
    x <- b[facility == "Suncor" & inventory == "NEI 2020"][order(pollutant, -emissions_t_yr)]
    x[, .(Pollutant = fifelse(pollutant == "benzene", "Benzene", fifelse(pollutant == "methane", "Methane", pollutant)), `Process category` = category,
          `Reported (t/yr)` = sprintf(fifelse(emissions_t_yr < 10, "%.2f", "%.0f"), emissions_t_yr), `Share of pollutant` = sprintf("%.0f%%", 100*share_of_facility),
          `Process rows` = as.integer(n_processes))] }, width = "80%")
  output$su_inv <- renderTable({ b <- S$suncor$inventory; req(b)
    x <- b[source == "Suncor"]; x <- x[, .(Pollutant = full_name(sp), Inventory = inventory, `Reported (t/yr)` = sprintf("%.2f", tpy))]
    x <- rbind(x, data.table(Pollutant = c("Benzene", "Benzene", "Hydrogen sulfide (H2S)"), Inventory = c("EPA TRI 2025", "NEI 2023", "NEI 2023"), `Reported (t/yr)` = c("1.58", "2.02", "2.64")))
    tri <- S$suncor$tri_benzene   # TRI Form R air releases, pounds -> metric t
    if (!is.null(tri)) x <- rbind(x, tri[, .(Pollutant = "Benzene", Inventory = sprintf("EPA TRI %d (stack + fugitive)", reporting_year),
      `Reported (t/yr)` = sprintf("%.2f", sum(release_lb) / 2204.62)), by = reporting_year][, reporting_year := NULL])
    est <- data.table(Pollutant = c("Hydrogen sulfide (H2S)", "Hydrogen sulfide (H2S)", "Benzene"), Inventory = c("This study: community network, 2025", "This study: CM2 downwind pair, 2025", "This study: Method 325 samplers"),
      `Reported (t/yr)` = c(f0(SUN_H2S, 1), f0(CM2H$Q_tpy, 1), f0(BZ$Q_suncor_tpy, 2)))
    rbind(x, est)[order(Pollutant, grepl("^This study", Inventory), Inventory)] }, width = "80%")
  # ---------- Hite ----------
  output$hi_map <- renderPlotly({ ha <- S$geo$hite_areas; req(ha); p <- plot_ly()
    for (k in c("plant_boundary", "wastewater_basin", "tank_digester_area")) { r <- rings(ha[kind == k], "osm_way_id")
      p <- add_poly(p, r$lat, r$lon, c(plant_boundary = "Plant boundary", wastewater_basin = "Treatment basins", tank_digester_area = "Digesters and tanks")[[k]],
        c(plant_boundary = "#636363", wastewater_basin = "#2171b5", tank_digester_area = "#8c510a")[[k]], c(plant_boundary = 0.05, wastewater_basin = 0.45, tank_digester_area = 0.6)[[k]]) }
    s <- SRC[src_id %in% c("HiteMain", "HiteNorth")]
    p <- add_trace(p, data = s, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 16, color = "#b2182b"), name = "Model source points",
      hovertext = ~source, hoverinfo = "text", inherit = FALSE)
    base_map(p, 14.2, list(lat = 39.812, lon = -104.957))
  })
  output$hi_tab <- renderTable({ data.table(Quantity = c("H2S, whole site (2025, community network)", "H2S reported to CDPHE (cogeneration plant, 2024)",
      "Methane, car transects (Oct 2025)", "Methane, CDPHE mobile labs (2023-2025)", "Methane reported to EPA GHGRP"),
    Value = c(sprintf("%s t/yr", f0(HITE_H2S, 1)), "1.9 t/yr", if (is.null(CAR)) "n/a" else sprintf("%s kg/h (%s-%s)", f0(CAR$Q_median), f0(CAR$Q_min), f0(CAR$Q_max)),
      if (is.null(VAN)) "n/a" else sprintf("%s kg/h (%s-%s)", f0(VAN$Q_tpy / 8.76), f0(VAN$lo / 8.76), f0(VAN$hi / 8.76)), "none (no record)")) }, width = "70%")
  # ---------- Phillips 66 ----------
  output$pp_map <- renderPlotly({ g <- S$geo; L <- input$pp_layers; p <- plot_ly()
    if ("scan" %in% L && !is.null(S$p66$scan)) { sc <- S$p66$scan[wind == input$pp_wind & dLL > 0]
      p <- add_trace(p, data = sc, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 14, color = ~dLL, colorscale = "Viridis", opacity = 0.6,
        showscale = TRUE, colorbar = list(title = "LL gain", len = 0.4, y = 0.3)), name = "Source-location scan", hovertext = ~sprintf("Log-likelihood gain %.1f", dLL), hoverinfo = "text", inherit = FALSE) }
    if ("suncor" %in% L) { if (!is.null(g$suncor_fence)) { x <- closed(g$suncor_fence); p <- add_poly(p, x$lat, x$lon, "Suncor fence", "#2166ac", 0.06) }
      if (!is.null(g$suncor_tanks)) { r <- rings(g$suncor_tanks[grepl("^in_", cluster)], "cluster"); p <- add_poly(p, r$lat, r$lon, "Suncor south tank farm", "#4393c3", 0.25) } }
    if ("nustar" %in% L && !is.null(g$nustar)) { x <- closed(g$nustar); p <- add_poly(p, x$lat, x$lon, "NuStar (Sunoco) terminal", "#7b3294", 0.2) }
    if ("tanks" %in% L) { a <- g$p66_sources[source == "P66_TANKS_AREA"]
      if (nrow(a)) p <- add_poly(p, c(a$lat_min, a$lat_max, a$lat_max, a$lat_min, a$lat_min), c(a$lon_min, a$lon_min, a$lon_max, a$lon_max, a$lon_min), "Phillips 66 tank area", "#1a9850", 0.1)
      t <- g$p66_tanks; if (!is.null(t)) p <- add_trace(p, data = t, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = ~pmax(8, diameter_m / 2.5), color = "#1a9850", opacity = 0.8),
        name = "Phillips 66 tanks", hovertext = ~sprintf("Tank %s, about %.0f m across; benzene (TRI 2025 share) %.3f t/yr", label, diameter_m, benzene_TRI2025_t_yr), hoverinfo = "text", inherit = FALSE) }
    if ("rack" %in% L) { r <- g$p66_sources[source == "P66_VCU"]; if (nrow(r)) p <- add_trace(p, data = r, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon,
      marker = list(size = 18, color = "#e31a1c"), name = "Loading rack and vapor combustion unit", hovertext = "Truck loading rack ('Conoco fuel rack') and vapor combustion unit (37.5 m stack), about \u00b150 m", hoverinfo = "text", inherit = FALSE) }
    if ("paths" %in% L && !is.null(g$p66_paths) && !is.null(S$p66$summary)) { b <- S$p66$summary[compound == "Benzene"]; pth <- merge(g$p66_paths, b[, .(path, pct_detect, max)], by = "path")
      pal <- colorRampPalette(c("#fcbba1", "#67000d"))(100)
      for (i in seq_len(nrow(pth))) { cc <- pal[pmin(100, pmax(1, round(pth$pct_detect[i] / 15 * 100)))]
        p <- add_trace(p, type = "scattermapbox", mode = "lines+text", lat = c(pth$analyzer_lat[i], pth$reflector_lat[i]), lon = c(pth$analyzer_lon[i], pth$reflector_lon[i]),
          text = c(paste("Path", pth$path[i]), ""), textposition = "top left", line = list(color = cc, width = 7), name = "Fence paths (darker = more benzene detections)", legendgroup = "paths", showlegend = i == 1,
          hovertext = sprintf("Path %d (%s): benzene above detection in %.1f%% of 5-min values; highest %.0f ppb", pth$path[i], pth$description[i], pth$pct_detect[i], pth$max[i]), hoverinfo = "text", inherit = FALSE) } }
    base_map(p, 15.2, list(lat = 39.7975, lon = -104.9420)) |> layout(legend = list(orientation = "h", x = 0, y = -0.02, yanchor = "top", bgcolor = "rgba(255,255,255,0.8)"))
  })
  output$pp_onsite <- renderDT({ d <- S$p66$onsite; req(d); DT_(d[, .(Wind = wind, Path = path, `From P66 (%)` = paste0(det_wind_from_P66_pct, " (", ci_P66, ")"),
    `From NuStar/Suncor (%)` = paste0(det_wind_from_NuStar_Suncor_pct, " (", ci_off, ")"), Ratio = paste0(ratio, " (", ratio_ci, ")"))], n = 6) })
  output$pp_month <- renderPlotly({ m <- S$p66$monthly; req(m); m <- copy(m)[, date := as.Date(paste0(mon, "-01"))]
    plot_ly(m, x = ~date, y = ~pct_detect, color = ~paste("Path", path), type = "scatter", mode = "lines") |>
      layout(yaxis = list(title = "% of 5-min values above detection"), xaxis = list(title = ""), legend = list(orientation = "h"),
        shapes = list(list(type = "line", x0 = as.Date("2025-08-01"), x1 = as.Date("2025-08-01"), y0 = 0, y1 = 1, yref = "paper", line = list(dash = "dash", color = "grey"))))
  })
  output$pp_tri <- renderPlotly({ t <- S$p66$tri; req(t); t <- melt(t[chemical == "Benzene"], id.vars = c("chemical", "medium"), variable.name = "year", value.name = "lb")
    t[, year := as.integer(as.character(year))]
    plot_ly(t, x = ~year, y = ~lb * 0.4536 / 1000, color = ~medium, type = "bar") |> layout(barmode = "stack", yaxis = list(title = "Benzene to air, TRI (t/yr)"), xaxis = list(title = ""),
      legend = list(orientation = "h"), margin = list(t = 10))
  })
  # ---------- health ----------
  HB <- S$health
  output$hb_bench <- renderDT({ req(HB); d <- HB[pollutant == input$hb_sp]
    DT_(setnames(d[, .(Benchmark = benchmark, Agency = agency, `ug/m3` = value_ugm3, ppb = value_ppb, Averaging = averaging, `Compared with` = compare_with, Type = kind, Note = note)], "ug/m3", "\u00b5g/m\u00b3"), n = 10) })
  hb_data <- reactive({ k <- input$hb_sp; yr <- input$hb_year; req(H[[k]])
    i <- format(H$t, "%Y", tz = TZ) == yr; tt <- H$t[i]
    hh <- SITE$h2s_hourly   # paper's hourly H2S (step 131 rules); in a site-year with T101 hours, only those are used
    out <- if (k == "h2s" && !is.null(hh)) { d <- hh[format(t, "%Y", tz = TZ) == yr]
      d[, keep := if (any(instrument == "T101")) instrument == "T101" else TRUE, by = site]
      d <- d[keep == TRUE][, if (.N >= 24 * 60) .SD, by = site]
      split(d[, .(site, t, v = if (input$hb_gain) v else raw)], by = "site") } else lapply(colnames(H[[k]]), function(s) { v <- H[[k]][i, s]
      if (k == "h2s" && input$hb_gain) v <- v / gain_vec(s, tt)
      if (k == "h2s" && s == "CM8") v[tt >= CM8_BAD[1] & tt <= CM8_BAD[2]] <- NA
      if (sum(is.finite(v)) < 24 * 60) return(NULL); data.table(site = s, t = tt, v = v) })
    if (k == "h2s" && !is.null(B1) && yr %in% c("2025", "2026")) { b <- copy(B1)[format(t, "%Y", tz = TZ) == yr]
      if (nrow(b)) { b[, hr := as.POSIXct(ceiling(as.numeric(t) / 3600) * 3600, origin = "1970-01-01", tz = TZ)]
        b <- b[, .(v = if (sum(is.finite(h2s)) >= 45) mean(h2s, na.rm = TRUE) else NA_real_), by = .(t = hr)][, site := "BIRCH"]; out[[length(out) + 1]] <- b[, .(site, t, v)] } }
    rbindlist(out)
  })
  hb_stats <- reactive({ d <- hb_data(); req(nrow(d)); b <- HB[pollutant == input$hb_sp & is.finite(value_ppb) & kind != "regulatory" & !grepl("8-hour", benchmark)]
    d[, day := as.Date(format(t, "%Y-%m-%d", tz = TZ))][, mon := format(t, "%Y-%m", tz = TZ)]
    dd <- d[, .(v = if (sum(is.finite(v)) >= 18) mean(v, na.rm = TRUE) else NA_real_), by = .(site, day)]
    mm <- d[, .(v = if (sum(is.finite(v)) >= 0.75 * 24 * 28) mean(v, na.rm = TRUE) else NA_real_), by = .(site, mon)]
    an <- d[, .(v = mean(v, na.rm = TRUE), cover = sum(is.finite(v)) / (24 * 365)), by = site]
    rbindlist(lapply(seq_len(nrow(b)), function(j) { bj <- b[j]; thr <- bj$value_ppb
      x <- switch(bj$compare_with, `hourly mean` = d[, .(worst = max(v, na.rm = TRUE), n_over = sum(v > thr, na.rm = TRUE), n = sum(is.finite(v))), by = site],
        `daily mean` = dd[, .(worst = max(v, na.rm = TRUE), n_over = sum(v > thr, na.rm = TRUE), n = sum(is.finite(v))), by = site],
        `monthly mean` = mm[, .(worst = suppressWarnings(max(v, na.rm = TRUE)), n_over = sum(v > thr, na.rm = TRUE), n = sum(is.finite(v))), by = site],
        `annual mean` = an[cover >= 0.75, .(worst = v, n_over = as.integer(v > thr), n = 1L), by = site])   # annual means need >= 75% of hours, as in the paper
      x[, `:=`(benchmark = sprintf("%s (%s, %s ppb, %s)", bj$benchmark, bj$agency, bj$value_ppb, bj$averaging), short = if (!is.null(bj$short)) bj$short else bj$benchmark, value = bj$value_ppb, unit = sub(" mean", "", bj$compare_with), ratio = worst / thr)] }))
  })
  output$hb_plot <- renderPlotly({ s <- hb_stats(); req(nrow(s)); s <- s[is.finite(ratio)]
    s[, lab := sprintf("%s\n%s ppb, %s", short, value, unit)]
    lv <- unique(s[order(value)]$lab); s[, lab := factor(lab, levels = lv)]
    s[, site := factor(site, levels = intersect(c(paste0("CM", 1:10), "BIRCH"), unique(site)))]
    plot_ly(s, x = ~site, y = ~lab, z = ~log10(pmax(ratio, 0.01)), type = "heatmap", zmin = -1.5, zmax = 1.5,
      colorscale = list(c(0, "#2166ac"), c(0.5, "#f7f7f7"), c(1, "#b2182b")), text = ~ifelse(ratio >= 10, sprintf("%.0f", ratio), sprintf("%.1f", ratio)), texttemplate = "%{text}",
      hovertext = ~sprintf("%s<br>%s: highest %s mean %.2f ppb = %.2f times the benchmark; above it %d of %d %s periods", benchmark, site, unit, worst, ratio, n_over, n, unit), hoverinfo = "text",
      colorbar = list(title = "times the<br>benchmark", tickvals = c(-1, 0, 1), ticktext = c("0.1", "1", "10"))) |>
      layout(xaxis = list(title = ""), yaxis = list(title = ""), margin = list(l = 10))
  })
  output$hb_tab <- renderDT({ s <- hb_stats(); req(nrow(s)); s[, cell := sprintf("%d / %d", n_over, n)]
    w <- dcast(s, short + value + unit ~ site, value.var = "cell"); setorder(w, value)
    st <- intersect(c(paste0("CM", 1:10), "BIRCH"), names(w)); setcolorder(w, c("short", "value", "unit", st))
    setnames(w, c("short", "value", "unit"), c("Benchmark", "ppb", "Compared with")); DT_(w, n = 12) })
  # ---------- descriptive ----------
  output$oa_period_ui <- renderUI({ req(OAI); x <- OAI[site == input$oa_site & sp == input$oa_sp & type == input$oa_type]
    if (!nrow(x)) return(note("No figure for this combination (BTEX were measured only in 2025 at six sites; Birch has H2S only)."))
    selectInput("oa_period", "Period", unique(x$period)) })
  output$oa_img <- renderUI({ req(OAI); x <- OAI[site == input$oa_site & sp == input$oa_sp & type == input$oa_type]
    if (!is.null(input$oa_period) && input$oa_period %in% x$period) x <- x[period == input$oa_period]
    validate(need(nrow(x) > 0, "No figure for this combination.")); tags$img(src = file.path("openair", x$file[1]), style = "max-width: 100%; height: auto;") })
  output$oa_trends <- renderDT({ req(OAI); x <- OAI[type == "theilsen"]; req(nrow(x))
    DT_(x[, .(Site = site, Pollutant = names(OA_SP)[match(sp, OA_SP)], `Slope per year` = signif(slope, 2), `95% interval` = sprintf("%.2g to %.2g", lower, upper), p = signif(p, 2))], n = 12) })
  output$oa_summary <- renderDT({ d <- copy(RES$desc_site); req(d); d[, species := NULL]; setcolorder(d, c("label", "unit", "site", "year")); setnames(d, c("label", "frac_zero"), c("pollutant", "share_zero")); DT_(sig(d), n = 10) })
}
