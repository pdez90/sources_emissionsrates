# North Denver H2S explorer: CCND community network, CDPHE Birch Street, CDPHE mobile labs, and the emission
# estimates from the sources_emissionsrates pipeline.  Data: shiny_app/data/*.rds (built by prep_app_data.R).
# PRIVATE: the data folder holds Onterris native 5-min data and CDPHE 1-Hz mobile data. Run locally.
library(shiny); library(bslib); library(plotly); library(DT); library(data.table)

TZ <- "Etc/GMT+7"                                     # fixed MST, as in the pipeline
# private build (data/, git-ignored) if present, otherwise the public build (public_data/, committed)
DATA <- Find(function(d) file.exists(file.path(d, "meta.rds")), c("data", file.path("shiny_app", "data"), "public_data", file.path("shiny_app", "public_data")))
ld <- function(f) { for (d in unique(c(DATA, sub("(^|/)data$", "\\1public_data", DATA)))) { p <- file.path(d, f); if (file.exists(p)) return(readRDS(p)) }; NULL }   # private copy first, else public
META <- ld("meta.rds"); H <- ld("ccnd_hourly.rds"); H5 <- ld("ccnd_h2s_5min.rds"); WR <- ld("wind_regional.rds")
N5 <- ld("ccnd_native5.rds"); B1 <- ld("birch_1min.rds"); EV <- ld("events.rds"); RES <- ld("results.rds")
MOB <- ld("mobile_1hz.rds"); MOBS <- ld("mobile_summary.rds"); FIND <- ld("findings.rds")
if (is.null(META)) stop("No app data. Run: Rscript shiny_app/prep_app_data.R")
PRIVATE <- !is.null(N5) || !is.null(MOB)
TS_SRC <- c("Published 1-h means" = "hourly", "Published 5-min steps (H2S)" = "5min"); if (!is.null(N5)) TS_SRC <- c(TS_SRC, "Native 5-min (Onterris; 2024-25)" = "native5")
EV_SRC <- c("Published 5-min steps" = "5min"); if (!is.null(N5)) EV_SRC <- c(EV_SRC, "Native 5-min (Onterris)" = "native5")

SITES <- META$sites; SRC <- META$sources; SPI <- META$species; CCND <- setdiff(SITES$site, "BIRCH")
FULL <- c(h2s = "Hydrogen sulfide (H2S)", so2 = "Sulfur dioxide (SO2)", no2 = "Nitrogen dioxide (NO2)", co = "Carbon monoxide (CO)",
          tvoc = "Total volatile organic compounds (tVOC)", benz = "Benzene", tol = "Toluene", ebz = "Ethylbenzene", xyl = "Xylenes",
          tmb = "Trimethylbenzene", hcn = "Hydrogen cyanide (HCN)")
SPI <- copy(SPI)[, label := FULL[sp]]
full_name <- function(k) ifelse(k %in% names(FULL), FULL[k], k)
SP_CHOICES <- setNames(SPI$sp, paste0(SPI$label, ", ", SPI$unit))
MOB_SP <- setNames(c("h2s", "benz", "tol", "xyl", "tmb", "hcn"), FULL[c("h2s", "benz", "tol", "xyl", "tmb", "hcn")])
FAC <- tryCatch(META$facilities, error = function(e) NULL)
SITE_COL <- setNames(c("#1b9e77", "#d95f02", "#7570b3", "#e7298a", "#66a61e", "#e6ab02", "#a6761d", "#666666", "#1f78b4", "#b2df8a", "#000000"), SITES$site)
CENTER <- list(lat = 39.812, lon = -104.94)
fmt <- function(t) format(t, "%Y-%m-%d %H:%M:%S", tz = TZ)
unit_of <- function(k) SPI[sp == k]$unit
label_of <- function(k) { x <- SPI[sp == k]$label; if (length(x)) x else names(MOB_SP)[MOB_SP == k] }
T101 <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10")
CM8_BAD <- as.POSIXct(c("2025-02-20 00:00", "2025-03-04 00:00"), tz = TZ)      # CM8 analyzer start-up anomaly (H2S hidden)
CM8_MASK <- TRUE
gain_vec <- function(s, t) if (s %in% T101) ifelse(t >= META$t101_start, 1, META$gain) else rep(META$gain, length(t))
wind_from <- function(u, v) (atan2(-u, -v)*180/pi) %% 360
dest <- function(lat, lon, brg, d) list(lat = lat + d*cos(brg*pi/180)/110540, lon = lon + d*sin(brg*pi/180)/(111320*cos(lat*pi/180)))

# long table (t, site, value) of a CCND series between t0 and t1
ccnd_series <- function(k, sites, t0, t1, res = "hourly", gain = FALSE) {
  if (res == "native5" && !is.null(N5) && !is.null(N5[[k]])) { tt <- N5$t; M <- N5[[k]] }
  else if (res == "5min" && k == "h2s") { tt <- H5$t; M <- H5$h2s }
  else { if (is.null(H[[k]])) return(NULL); tt <- H$t; M <- H[[k]] }
  i <- which(tt >= t0 & tt <= t1); sites <- intersect(sites, colnames(M)); if (!length(i) || !length(sites)) return(NULL)
  d <- rbindlist(lapply(sites, function(s) { v <- M[i, s]; if (gain && k == "h2s") v <- v/gain_vec(s, tt[i]); data.table(t = tt[i], site = s, value = v) }))
  d <- d[is.finite(value)]
  if (k == "h2s" && CM8_MASK) d <- d[!(site == "CM8" & t >= CM8_BAD[1] & t <= CM8_BAD[2])]
  d
}
aggregate_ts <- function(d, by) {
  if (by == "none") return(d)
  sec <- c(hour = 3600, day = 86400)[[by]]
  d[, tb := as.POSIXct(floor((as.numeric(t) + 7*3600)/sec)*sec - 7*3600, origin = "1970-01-01", tz = TZ)][, .(value = mean(value)), by = .(t = tb, site)]
}
regional_wind <- function(t0, t1) { i <- which(WR$t >= t0 & WR$t <= t1); data.table(t = WR$t[i], u = WR$u[i], v = WR$v[i])[, `:=`(ws = sqrt(u^2 + v^2), wd = wind_from(u, v))][] }
# maps drawn while off screen can stay blank until redrawn: nudge each map once after it renders
base_map <- function(p, zoom = 12, center = CENTER) layout(p, mapbox = list(style = "open-street-map", zoom = zoom, center = center), margin = list(l = 0, r = 0, t = 0, b = 0), legend = list(x = 0.01, y = 0.99)) |>
  htmlwidgets::onRender("function(el) { setTimeout(function() { if (el.layout && el.layout.mapbox) Plotly.relayout(el, {'mapbox.zoom': el.layout.mapbox.zoom}); }, 1500); }")
# sources drawn as rings (black disc, white center) so they stand apart from the filled monitor circles
SRC_COL <- c("#b2182b", "#f4a582", "#2166ac", "#7b3294", "#1a9850", "#a6d96a")[seq_len(nrow(SRC))]
if (!"where" %in% names(SRC)) SRC[, where := ""]
SRC <- copy(SRC)
if (!is.null(RES$bottomup) && "src_id" %in% names(SRC)) {        # add each source's reported H2S to its hover text
  fac_of <- c(HiteMain = "Hite", HiteNorth = "Hite", Suncor = "Suncor", Trumbull = "Trumbull", DenverRoofing = "DenverRoofing")
  h_rep <- RES$bottomup[sp == "h2s" & inventory == "CDPHE TAC 2024"]; v_rep <- h_rep$tpy[match(fac_of[SRC$src_id], h_rep$source)]
  SRC[, where := paste0(where, ifelse(is.na(v_rep), "", sprintf("<br>H2S reported to CDPHE for 2024: %.1f t/yr%s", v_rep,
    ifelse(src_id %in% c("HiteMain", "HiteNorth"), " (whole site, cogeneration plant)", ""))))]
}
add_sources <- function(p) {                          # each modeled source: a colored ring with its own legend entry
  for (j in seq_len(nrow(SRC))) p <- p |>
    add_trace(data = SRC[j], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 20, color = SRC_COL[j]),
      name = SRC$source[j], legendgroup = "src", hovertext = ~paste0("<b>", source, "</b> (modeled source)<br>", where), hoverinfo = "text",
      hoverlabel = list(bgcolor = SRC_COL[j]), inherit = FALSE) |>
    add_trace(data = SRC[j], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 9, color = "white"),
      showlegend = FALSE, legendgroup = "src", hovertext = ~paste0("<b>", source, "</b> (modeled source)<br>", where), hoverinfo = "text",
      hoverlabel = list(bgcolor = SRC_COL[j]), inherit = FALSE)
  p
}
# other permitted facilities in the study box: EPA TRI (all chemicals) and CDPHE TAC 2024 H2S reporters
add_facilities <- function(p) {
  if (is.null(FAC)) return(p)
  tri <- FAC[source_list == "EPA TRI 2021-2023"]; h <- FAC[source_list != "EPA TRI 2021-2023"]
  p |> add_trace(data = tri, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 7, color = "#636363", opacity = 0.8),
      name = "TRI facility (any chemical)", hovertext = ~sprintf("<b>%s</b><br>EPA TRI, %s<br>largest yearly release, all chemicals: %s lb", name, tri_years,
        format(round(tri_releases_lb_max), big.mark = ",")), hoverinfo = "text", inherit = FALSE) |>
    add_trace(data = h, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 12, color = "#ff7f00"),
      name = "Reports H2S to CDPHE (TAC 2024)", hovertext = ~sprintf("<b>%s</b><br>H2S reported to CDPHE for 2024: %.2f t/yr", name, tac_h2s_tpy), hoverinfo = "text", inherit = FALSE)
}
intro <- function(...) div(class = "mb-3", style = "max-width: 1100px;", p(...))
note <- function(...) div(class = "text-muted small", ...)
dr_default <- c(as.Date("2025-01-01"), as.Date("2025-12-31"))
DT_ <- function(d, n = 10, ...) datatable(d, rownames = FALSE, options = list(pageLength = n, scrollX = TRUE, dom = "tip"), ...)
# 3 significant digits, leaving whole-number columns (years, counts) untouched
sig <- function(d) { d <- copy(d); for (j in names(d)) { x <- d[[j]]
  if (is.numeric(x) && !all(is.na(x) | x == round(x))) set(d, j = j, value = signif(x, 3)) }; d }

source("site_pages.R", local = TRUE)
source("investigate.R", local = TRUE)

# ============================== UI ==============================
ui <- page_navbar(
  title = "North Denver air", id = "main", theme = bs_theme(version = 5, bootswatch = "flatly"), fillable = FALSE,
  header = GOTO_JS,
  nav_menu("What did we find?",
    nav_panel("Overview", value = "Overview", overview_ui),
    nav_panel("What have we learned?", value = "Learned", learned_ui)),
  nav_menu("What is in the air?",
    nav_panel("Hydrogen sulfide", value = "H2S",
      h2s_story_ui,
      accordion(open = FALSE, class = "mb-3", accordion_panel("Technical detail: how we estimated emissions and tested model uncertainty",
        navset_card_tab(
          nav_panel("Technical summary",
            div(style = "max-width: 1100px;",
              h4("From plume encounters to annual emissions"),
              intro("Current results (analysis built ", textOutput("f_built", inline = TRUE), "). In these tabs, t/yr means metric tons per year,",
                " a known-source simulation is a computer experiment in which the true emissions are known, and transport hours are",
                " hours with sufficiently steady winds to trace pollution."),
              h5("How much H2S does Hite emit?"),
              tags$ul(
                tags$li(tags$b("Preferred estimate: about {hite_headline} t/yr."), " Based primarily on the higher-quality (reference-grade Teledyne T101) monitors",
                  " (CM1, CM2, CM7, CM8, CM10) and corrected with known-source simulations: {t101_q10_cal} t/yr with the rolling background,",
                  " {t101_cw_cal} with matched crosswind controls, {t101_gam_cal} with the joint background model and {t101_aermod_cal} with AERMOD. That is about",
                  " ", round(HITE_H2S/1.93), " times the 1.9 t/yr reported for the site's cogeneration plant. CM6 also has a T101 but is left out of",
                  " every estimate: it reported no H2S after September 2025 (66% of 2025 present)."),
                tags$li(tags$b("Reference estimate: {hite_ref} t/yr ({hite_ref_lo}-{hite_ref_hi})"), " (all eight sites, published 5-min data, before calibration; the interval is statistical; in simulated years with a known rate of 21 t/yr and realistic errors in wind, plume spread and background, the same method returned {hite_wide_lo} to {hite_wide_hi} t/yr, 5th to 95th percentile), kept",
                  " for comparison with earlier versions."),
                tags$li(tags$b("How the result changes with the calculation."), " With the T101 sites, different estimation methods produced similar results, about 20-25",
                  " t/yr. Estimates from the original low-cost sensors varied substantially across methods, from about 1 to 58 t/yr with the background",
                  " method, so they are not used for the anchor."),
                tags$li(tags$b("How atmospheric models represent pollutant movement."), " On the same hours and the same hourly method, EPA's AERMOD model gives {aermod_h} t/yr ({aermod_h_lo} to {aermod_h_hi})",
                  " and the Gaussian model {gauss_h} ({gauss_h_lo} to {gauss_h_hi}). Calibrated against its own simulations, AERMOD implies {aa_implied} and the Gaussian model {gg_implied} t/yr, and crossing the two gives {cross5_lo} to {cross5_hi} t/yr with the 5-minute configuration and {cross_lo} to {cross_hi} t/yr with the harmonised hourly configuration.",
                  " A Gaussian model that makes every night neutral gives about {neutral_night} t/yr; the meteorological record puts about {night_stable_pct}% of night transport hours in stable or",
                  " slightly stable air, so that case is a less-supported sensitivity scenario, not a central estimate.")),
              h5("Why four occasions when mobile monitors passed through elevated pollution imply {mobile_mean} t/yr"),
              intro("An earlier mobile study annualized four selected plume peaks to an average of {mobile_mean} t/yr. Simulations with a",
                " known source reproduce this gap through peak selection, background variability, instrument resolution and",
                " mismatched averaging times. Three of the four encounters were reproduced without adding a simulated Hite source to",
                " the empirical background.",
                " The same selection effect appears at the Suncor refinery for H2S and benzene, so it is a property of the",
                " method, not of the plant."),
              h5("When to monitor"),
              intro("Every routine CDPHE mobile-lab drive in this record (203 sampling days, 205 vehicle-days, 2023-2025) was",
                " between 07:00 and 17:00 MST (08:00-18:00 local daylight time in summer), yet",
                " weekday working hours account for only about",
                " {work_hours_pct}% of the H2S concentration burden attributed to Hite. At the nearest community monitor (CM8), {cm8_unattrib_pct}% of the",
                " observed H2S burden occurs in conditions too calm or variable to attribute to a source, and {ep_night_pct}% of the {ep_n}",
                " episodes with hourly H2S above 10 ppb (April to December 2025) began between 6 pm and 8 am. CDPHE's four night",
                " surveys (8 Dec 2025, 9 Mar, 8 Jun and 24 Aug 2026) found sustained elevated H2S, with recorded peaks of 416 ppb",
                " (June) and 607 ppb (August) and readings above the analyzer's typical calibration range (CDPHE flag HI, at or",
                " above 100 ppb, still within its linear range), beside the plant and the Delgany interceptor in June and August, with methanethiol, and little in December and",
                " March. Burden under calm, unattributable conditions is not assigned to Hite or any other source."),
              h5("Different questions need different monitoring"),
              tableOutput("f_objectives"),
              note("Suggested by the virtual-campaign experiments at Hite; not tested at other facilities."))),
          nav_panel("H2S estimate",
            intro("Annual H2S from Hite (t/yr) by sensor group, background method and dispersion model. 'Calibrated' corrects",
              " each estimate using simulations with a known emission rate (5-95% range in brackets). The original",
              " sensors give unstable results that depend strongly on the background method."),
            DTOutput("f_factorial"),
            note("Background: q10_6h = rolling 10th percentile over 6 h; crosswind = matched crosswind sites; gam = joint",
                 " background model. Birch is CDPHE's Birch Street T101 (Oct-Dec 2025 only). The AERMOD rows with the crosswind and joint",
                 " backgrounds vary widely and are shown for completeness; the preferred estimate uses AERMOD only with the rolling background.")),
          nav_panel("How certain are our estimates?",
            intro("Each row simulates a year of observations with one dispersion model as 'truth' and estimates emissions with",
              " another. Calibrated against its own simulations, AERMOD implies {aa_implied} and the Gaussian model {gg_implied} t/yr, and",
              " crossing the assumptions gives {cross_lo} to {cross_hi} t/yr with the harmonised hourly configuration shown here ({cross5_lo} to {cross5_hi} with the 5-minute configuration). These are sensitivity experiments, not",
              " measurements of the true rate. The AERMOD runs were redone in December 2026 with a complete 2025 weather record; an earlier weather file was missing more than half the year."),
            DTOutput("f_cross"),
            h5("How still is the air at night? (weather records only, no H2S data used)"),
            intro("A Gaussian model that treats every night as neutral gives about {neutral_night} t/yr. The meteorological record does not",
              " support that assumption: AERMET classifies about {night_stable_pct}% of night transport hours as stable or slightly stable.",
              " That result is kept as a less-supported sensitivity."),
            DTOutput("f_stab")),
          nav_panel("Monitoring design",
            intro("Virtual campaigns drawn from the continuous 2025 record, each with the same sampling budget. The table gives",
              " the budget at which 90% of campaigns come within +/-50% of the full-record estimate."),
            DTOutput("f_budget"),
            h5("How should we spend a limited monitoring budget?"), DTOutput("f_obj_all"),
            note("capture_top5 = share of the top 5% of concentration hours captured; within50_q10 = share of campaigns within",
                 " +/-50% (reference estimator); med_ratio = median ratio to the full-record estimate.")),
          nav_panel("Mobile peaks",
            intro("Four selected daytime plume peaks implied an average of {mobile_mean} t/yr. Three of the four were reproduced on the",
              " same route without adding a simulated Hite source to the empirical background; the fourth is a real plume, inflated four- to six-fold. Averaging the data before",
              " selecting plumes reduces the inflation only partly; keeping non-plume periods as zeros substantially reduces the",
              " peak-selection bias."),
            h5("Why four high readings give a misleading annual estimate"), DTOutput("f_audit"),
            h5("How measurement frequency changes emission estimates (computer experiment with known emissions of 25 t/yr, and one with no source)"), DTOutput("f_avg"),
            h5("Does the same sampling problem occur at Suncor?"),
            intro("Inflation = estimate / true rate in simulations with a known Suncor source; Hite shown for comparison."),
            DTOutput("f_suncor")),
          nav_panel("Night sulfur",
            intro("Methanethiol from CDPHE's PTR mass spectrometer on the June and August 2026 night drives, against H2S. These",
              " are unit-mass values: other ions at the same mass may contribute, so the ratios are provisional. Near the",
              " Delgany interceptor there is about eight times more methanethiol per ppb of H2S than beside the plant."),
            DTOutput("f_mt")),
          nav_panel("Methane & satellite",
            intro(paste("Probability that", N_SC, "satellite scenes all miss Hite's methane, by total rate and how it is split"),
              " (N = number of separate emitters, d = share of time each emits). A concentrated source of a few hundred kg/h",
              " would almost certainly have been seen; the same total spread over many intermittent sources often would not."),
            DTOutput("f_sat"))))), WORKING),
    nav_panel("Benzene", value = "Benzene", benzene_ui),
    nav_panel("Methane", value = "Methane", methane_ui)),
  nav_menu("Where does it come from?",
    nav_panel("Metro Water Recovery (Hite)", value = "Hite", hite_ui),
    nav_panel("Suncor refinery", value = "Suncor", suncor_ui),
    nav_panel("Phillips 66 terminal", value = "P66", p66_ui)),
  nav_menu("What does this mean for residents?",
    nav_panel("Health context", value = "Health", health_ui),
    nav_panel("Are residents being informed?", value = "Alerts", alerts_ui),
    nav_panel("By neighborhood, season and time of day", value = "Descriptive", descriptive_ui)),
  nav_panel("What are monitoring systems missing?", value = "Questions", questions_ui),
  nav_panel("What should change?", value = "Change", change_ui),
  nav_panel("Investigate", value = "Investigate", investigate_ui),
  nav_menu("Explore the data",
    nav_panel("Map", value = "Map",
      layout_sidebar(sidebar = sidebar(width = 300,
          selectInput("m_sp", "Pollutant", SP_CHOICES, "h2s"),
          dateRangeInput("m_dr", "Period", dr_default[1], dr_default[2], min = "2021-08-16", max = "2026-06-30"),
          radioButtons("m_stat", "Statistic", c("Mean" = "mean", "95th percentile" = "p95", "Share of hours > 0" = "nz"), "mean"),
          checkboxInput("m_gain", "Correct H2S for sensor gain", TRUE),
          checkboxInput("m_fac", "Show other permitted facilities (EPA TRI, CDPHE H2S reports)", TRUE),
          if (!is.null(MOBS$grid)) checkboxInput("m_mob", "Overlay mobile 200 m grid means", FALSE),
          note("CCND values are the published 1-h means. Gain correction divides the original sensors by 0.70 (from the",
               " comparison of CM4 with Birch Street, about 150 m apart); T101 sites from 2025 are not corrected. Birch is shown for H2S from Oct 2025.")),
        intro("This map shows the ten CCND community monitors (CM1 to CM10), the CDPHE reference monitor at Birch Street, and the",
          " emission sources in the model, drawn as colored rings and named in the legend: the main and north areas of Metro Water",
          " Recovery's Robert W. Hite Treatment Facility, the Suncor refinery and two Owens Corning asphalt plants west of",
          " Hite. Grey points mark other facilities in EPA's Toxics Release Inventory (TRI) and orange points",
          " mark facilities that reported H2S to CDPHE for 2024; the 'Why these sources' tab under Sources & emissions explains the",
          " choice. Each monitor takes the color of the statistic",
          " you choose for the selected pollutant and period, and the table below lists the same values. The gain correction divides",
          " readings from the original low-cost sensors by 0.70, because a comparison between the original sensor at CM4 and the state analyzer at Birch Street, about 150 m apart (October to December 2025),",
          " showed that they capture about 70% of a plume. Hover over any point to see its name."),
        card(full_screen = TRUE, card_header("Sites and sources"), plotlyOutput("m_map", height = "560px")),
        card(card_header("Site statistics"), DTOutput("m_tab")))),
    nav_panel("Time series", value = "Time series",
      layout_sidebar(sidebar = sidebar(width = 300,
          selectInput("t_sp", "Pollutant", SP_CHOICES, "h2s"),
          selectizeInput("t_sites", "Sites", CCND, c("CM4", "CM8", "CM10"), multiple = TRUE),
          dateRangeInput("t_dr", "Period", as.Date("2025-10-01"), as.Date("2025-10-31"), min = "2021-08-16", max = "2026-06-30"),
          radioButtons("t_src", "CCND data", TS_SRC, "hourly"),
          radioButtons("t_agg", "Average to", c("Automatic" = "auto", "None" = "none", "Hour" = "hour", "Day" = "day"), "auto"),
          checkboxInput("t_gain", "Correct H2S for sensor gain", FALSE),
          checkboxInput("t_birch", "Add Birch Street (H2S, 1-min, Oct 2025 on)", TRUE),
          note("Automatic averaging: none up to 14 days, hourly up to 120 days, daily beyond. The lower panel is the",
               " regional transport wind (CM8 x 1/0.37): direction the wind blows from, colored by speed.")),
        intro("Plot any pollutant at any set of monitors over time. Short periods show every value; longer periods are averaged",
          " to hourly or daily means so that the chart stays readable. The lower panel shows the direction the regional wind blew",
          " from, shaded by speed, so you can see where the air came from when concentrations rose. A spike at CM8 with wind from",
          " the southwest, for example, points back toward Hite. Birch Street, a reference-grade analyzer, adds an independent",
          " check from October 2025 onward."),
        card(full_screen = TRUE, plotlyOutput("t_plot", height = "620px")))),
    nav_panel("Patterns", value = "Patterns",
      layout_sidebar(sidebar = sidebar(width = 300,
          selectInput("p_sp", "Pollutant", SP_CHOICES, "h2s"),
          selectizeInput("p_sites", "Sites", CCND, c("CM2", "CM4", "CM8", "CM9"), multiple = TRUE),
          dateRangeInput("p_dr", "Period", dr_default[1], dr_default[2], min = "2021-08-16", max = "2025-12-31"),
          checkboxInput("p_gain", "Correct H2S for sensor gain", TRUE),
          radioButtons("p_rose", "Wind rose statistic", c("Mean concentration" = "mean", "Chance of exceeding site 90th percentile (CPF)" = "cpf"), "mean"),
          sliderInput("p_ws", "Minimum wind speed for roses (m/s)", 0, 3, 0.8, 0.1),
          note("Roses use the regional wind; a lobe points toward the direction the polluted air came from.")),
        intro("These charts show how concentrations change with the time of day, the day of the week, the month and the wind",
          " direction. H2S at most monitors peaks overnight and in the early morning, when calm, stable air keeps odors near the",
          " ground, and falls in the afternoon as the air mixes. A pollution rose gives the average concentration for each wind",
          " direction, so a long petal points toward the direction the polluted air came from. The CPF option shows instead how",
          " often a monitor exceeds its own 90th percentile from each direction, which picks out strong, occasional plumes."),
        takeaway("the hours of the day and the wind directions with the highest values.",
          "hydrogen sulfide at most monitors peaks overnight and in the early morning and falls in the afternoon.",
          "on calm nights there is no meaningful wind direction, so the roses describe only the hours with steady wind."),
        navset_card_tab(full_screen = TRUE,
          nav_panel("Diurnal", plotlyOutput("p_diurnal", height = "460px")),
          nav_panel("Weekday", plotlyOutput("p_week", height = "460px")),
          nav_panel("Monthly", plotlyOutput("p_month", height = "460px")),
          nav_panel("Hour x month", plotlyOutput("p_heat", height = "460px")),
          nav_panel("Pollution roses", plotlyOutput("p_rose_plot", height = "560px"))))),
    nav_panel("Plumes", value = "Plumes",
      layout_sidebar(sidebar = sidebar(width = 300,
          radioButtons("e_set", "Event set", c("2025, CCND (CM8 wind)" = "2025", "Q4 2025, CCND + Birch (Birch wind)" = "q4_2025"), "2025"),
          checkboxGroupInput("e_cls", "Attribution", c("Hite", "Refinery", "ambiguous", "other/local", "stagnation"), c("Hite", "Refinery")),
          sliderInput("e_min", "Minimum peak H2S enhancement (ppb)", 0, 30, 2, 1),
          sliderInput("e_nsites", "Minimum sites", 1, 10, 1, 1),
          radioButtons("e_ts", "H2S shown", EV_SRC, "5min"),
          note("Select a row to see the plume. Lines on the map run upwind from each site that saw the plume, along the",
               " regional wind at its peak; where they converge indicates a candidate source location. 'final' combines geometry and",
               " chemistry; 'geom_attrib' is geometry alone.")),
        intro("The pipeline searches the network for plumes: periods when H2S rises well above its recent background at a monitor",
          " for at least 15 minutes. Plumes seen at several monitors within 45 minutes are merged into one event. The wind at each",
          " monitor that saw the plume, and at each downwind monitor that stayed clean, sets the probability that the event came",
          " from each source; plume chemistry, such as the extra benzene, CO and NO2 that refinery plumes carry, adds supporting",
          " evidence. Choose an event in the table to see where it came from. Red lines on the map run upwind from each monitor",
          " that saw the plume, and the source lies where they meet. Events in calm air are labelled stagnation, because the wind",
          " cannot point to a source."),
        card(card_header("Detected network events"), DTOutput("e_tab")),
        layout_columns(col_widths = c(6, 6),
          card(full_screen = TRUE, card_header("Where it came from"), plotlyOutput("e_map", height = "480px")),
          card(full_screen = TRUE, card_header("H2S at every site (+/- 3 h)"), plotlyOutput("e_ts_plot", height = "480px"))),
        layout_columns(col_widths = c(4, 8),
          card(card_header("Source probability"), plotlyOutput("e_post", height = "300px")),
          card(card_header("Sites that saw it: co-pollutants (enhancement over the 35 min around the peak)"), DTOutput("e_sites"))),
        intro("The animation below replays the selected event at 5-minute steps, from an hour before it starts to an hour after",
          " it ends. The black and yellow marker is the suspected source: the source the event is attributed to, or, for events",
          " the attribution leaves open, the most likely location from the map further down. The gray fan shows which way air from",
          " that source travelled at each step, widening with distance as a plume does. Each monitor is colored by its H2S",
          " reading and grows as it comes to sit directly downwind of the suspected source, so a monitor that turns red while",
          " large supports the attribution, and one that turns red while small points elsewhere. The wind comes from the CCND",
          " CM8 vane with its speed scaled to match Birch Street (the Birch Street anemometer for the Q4 2025 event set). Press",
          " Play, or drag the slider to step through it."),
        card(full_screen = TRUE, card_header("Plume animation"), plotlyOutput("e_anim", height = "560px")),
        intro("The network can narrow down where an event came from even without a model of the emissions. Each monitor that saw",
          " the plume says the source lies somewhere upwind of it, in a wedge along the wind direction at its peak; each monitor",
          " that sat downwind of a location but stayed clean says the source is probably not there. Combining these clues for every",
          " monitor gives the map below: the brighter a cell, the better a source there explains which monitors saw the plume and",
          " which did not. The highlighted cells hold 90% of the probability. The table lists how far the most likely cell lies",
          " from each modeled source."),
        layout_columns(col_widths = c(8, 4),
          card(full_screen = TRUE, card_header("Where could this event have come from?"), plotlyOutput("e_loc", height = "520px")),
          card(card_header("Most likely location"), DTOutput("e_loc_tab"))))),
    if (is.null(MOB)) nav_panel("Mobile labs",
      card(card_header("CDPHE mobile laboratories: summary"),
        intro("CDPHE's mobile laboratories drove through the area on about 200 days between February 2023 and June 2025,",
          " measuring H2S, BTEX and other gases every second. The second-by-second record is not public, so this version shows",
          " summaries. The first table compares each pass within 300 m of a monitor with the monitor's reading at the same time.",
          " The two do not track each other pass by pass, mainly because concentrations sit close to the instruments' detection",
          " limits. CCND xylenes also read several times higher than the mobile labs, which suggests that the CCND xylene channel",
          " reads high."),
        h5("Why mobile plume peaks overstate emissions"),
        intro("An earlier analysis of these drives inverted four selected Hite plume peaks and annualized them to an average of",
          " {mobile_mean} t/yr. Simulations along the vans' own routes with a known Hite rate reproduce the gap: the peak chain keeps only",
          " the largest excursions, whose estimates run about 30 times the true rate, and on the same routes without a simulated Hite",
          " source added to the empirical background it still keeps a plume in about one draw in five. Averaging the 1-s data before plume selection reduces this",
          " only partly (to about 17 times at 10 s; at 30 s and longer the method keeps no plume at all), whereas keeping the",
          " non-plume periods as zeros substantially reduces the peak-selection bias. Encounter fluxes are therefore not upper or lower bounds on the annual rate;",
          " they describe the moments the vans happened to sample. See Findings, 'Mobile peaks'."),
        h5("Do mobile laboratories and community monitors agree? (all passes)"), DTOutput("mo_pub_cmp"), h5("By site"), DTOutput("mo_pub_site"),
        h5("Mobile readings inside the study area, by year"), DTOutput("mo_pub_desc"))) else
    nav_panel("Mobile labs",
      navset_card_tab(
        nav_panel("Map of averages",
          layout_sidebar(sidebar = sidebar(width = 280, selectInput("mo_gsp", "Pollutant", MOB_SP[1:4], "h2s"),
              note("Mean of all 1-Hz readings in each 200 m cell, Feb 2023 - Jun 2025, cells with >= 60 s.")),
            intro("CDPHE's mobile laboratories drove through the area on about 200 days between February 2023 and June 2025,",
              " measuring H2S, BTEX and other gases every second. This map averages all readings inside each 200 m cell, which",
              " shows where concentrations stay higher along the roads the vans drove."),
            plotlyOutput("mo_grid", height = "600px"))),
        nav_panel("One drive",
          layout_sidebar(sidebar = sidebar(width = 300,
              selectInput("mo_day", "Day", NULL), selectInput("mo_sp", "Pollutant", MOB_SP, "h2s"),
              sliderInput("mo_smooth", "Smooth mobile readings (s)", 1, 120, 30, 1),
              note("Track inside the study area, colored by the mobile reading (every 2nd second). Circles are the CCND",
                   " sites, colored by their published 1-h mean over the drive (same color scale), where measured.")),
            intro("Pick a day to see the route a mobile lab drove and what it measured. The large circles show what the CCND",
              " monitors recorded over the same hours, on the same color scale, so you can compare the two directly. Mobile H2S",
              " readings are noisy at these low concentrations; the slider averages them over the number of seconds you choose."),
            layout_columns(col_widths = c(7, 5),
              plotlyOutput("mo_map", height = "560px"), plotlyOutput("mo_ts", height = "560px")))),
        nav_panel("Mobile vs fixed sites",
          layout_sidebar(sidebar = sidebar(width = 280, selectInput("mo_csp", "Pollutant", MOB_SP[1:4], "h2s"),
              radioButtons("mo_fix", "Fixed-site value", c("CCND published 1-h" = "ccnd1h", "CCND native 5-min" = "native5"), "ccnd1h"),
              note("Each point is one mobile pass within 300 m of a site (>= 30 s), against the fixed site at the same time.")),
            intro("Each point compares one mobile pass within 300 m of a monitor with the monitor's reading at the same time.",
              " If the instruments agreed, the points would lie along the dashed line. They do not track each other pass by pass,",
              " mainly because concentrations sit close to the detection limits of both instruments."),
            layout_columns(col_widths = c(7, 5), plotlyOutput("mo_scatter", height = "500px"), DTOutput("mo_cmp"))))))
    ),
  nav_menu("Methods and records",
    nav_panel("Violations and enforcement", value = "Violations", violations_ui),
    nav_panel("Timeline and documents", value = "Timeline", timeline_ui),
    nav_panel("Sources & emissions", value = "Sources",
      navset_card_tab(
        nav_panel("Why these sources",
          intro("The model treats a facility as an H2S source only when an emission inventory reports H2S from it. The table lists",
            " what each candidate facility reports to CDPHE's air toxics inventory for 2024 (TAC) and to EPA's 2020 National",
            " Emissions Inventory (NEI), and whether the model includes it."),
          intro("Hite's cogeneration plant reports 1.9 t/yr of H2S, and Metro's 2025 air permit notice for a planned gas-treatment",
            " unit lists about 108 t/yr of H2S in the biogas it would treat. No inventory covers H2S from the wastewater process",
            " itself, such as open tanks and incoming sewers, which is why this study measures it. Suncor reports 2.3 t/yr to CDPHE",
            " and 2.2 t/yr to the NEI. The two Owens Corning asphalt plants about 3.5 km west of Hite report 5.4 and 3.9 t/yr of",
            " H2S to CDPHE, more than Suncor, along with 24 and 3.4 t/yr of SO2 in the NEI, so the model includes them."),
          intro("The model leaves out the Phillips 66 terminal, which reports no H2S to either inventory, even though it sits",
            " about 800 m from Suncor and reports benzene, toluene and xylenes. It also leaves out United Asphalts, which reports",
            " less than 0.01 t/yr. No other facility in the study area reports H2S: of the 222 NEI facilities there, the NEI lists",
            " H2S only for Suncor, and most of the 35 TRI facilities nearby are metal finishers, concrete plants and chemical",
            " distributors."),
          h5("Reported emissions of candidate facilities (t/yr), and which sources were included in the model and why"), DTOutput("s_inv")),
        nav_panel("H2S emission rates",
          intro("The model estimates each source's H2S emissions by comparing what the monitors measured with what a Gaussian",
            " plume model predicts for a known emission rate. It uses every period when a monitor sat downwind of the source,",
            " including the many periods without a plume, so that a few large plumes do not inflate the result. The table shows",
            " the reference run (all eight sites, before simulation calibration): Hite {hite_ref} t/yr in 2025. The preferred estimate,",
            " anchored on the reference-grade T101 sites and calibrated with known-source simulations, is about {hite_headline} t/yr ({t101_aermod_cal} to",
            " {t101_cw_cal} across background methods and models; see Findings), about ", round(HITE_H2S/1.93), " times the only H2S reported for the site. The network",
            " inversion gave an apparent {sun_apparent} t/yr for the refinery area, similar to what the method returns at locations with no known source",
            " (median {sun_pl_med_lo} to {sun_pl_med_hi} t/yr at distance-matched places; the refinery sits at the {sun_pct_lo|ord} to {sun_pct_hi|ord} percentile). We therefore cannot reliably quantify",
            " refinery-area H2S emissions with the existing network. In simulations the refinery would have to emit about {sun_det} t/yr ({sun_det_lo} to {sun_det_hi}) to be detected in 80% of years. This does not mean the refinery releases no H2S. The two asphalt plants come to about {asphalt_est} tonnes a",
            " year by this method and {asphalt_joint} by a joint fit of all sources, about twice the {asphalt_rep} they report. They sit 2.4 to 9 km from",
            " the monitors, at the edge of what the method can resolve, and the ratio figure matches the largest fictitious-source",
            " value, so the measurements cannot pin down how much they emit."),
          layout_columns(col_widths = c(6, 6),
            card(card_header("Estimates (t/yr)"), DTOutput("s_est")),
            card(card_header("Checks"), DTOutput("s_checks"))),
          note("Zeros-retained ratio: total observed enhancement / total modeled footprint over every downwind period,",
               " median over sites, day-block bootstrap range. Null points are fictitious sources with no known emissions;",
               " an estimate that does not clearly exceed them is not distinguishable from background.")),
        nav_panel("Where else? (source scan)",
          layout_sidebar(sidebar = sidebar(width = 280,
              radioButtons("s_set", "Sites used", c("All" = "all", "Without CM9" = "no_cm9", "Without CM6 and CM9" = "no_cm6_cm9"), "no_cm6_cm9"),
              selectInput("s_rose_site", "Residual rose for site", CCND, "CM9"),
              note("After removing modeled Hite, Suncor and the asphalt plants, a trial source is placed at every grid node; color =",
                   " how much it improves the fit (1 = best). Peak: 550 m west of the modeled Hite center, the plant's",
                   " west edge where Metro's Delgany interceptor enters.")),
            intro("After the model removes the expected contributions of Hite, Suncor and the asphalt plants, some H2S remains unexplained.",
              " The scan places a trial source at each point of a grid and measures how much it improves the fit at all monitors;",
              " brighter points fit better. The best location lies about 550 m west of the modeled Hite center, at the plant's west",
              " edge, where Metro's Delgany interceptor sewer enters and where Metro has named H2S as an odor source. The rose on the",
              " right shows the unexplained H2S at one monitor for each wind direction."),
            layout_columns(col_widths = c(8, 4),
              plotlyOutput("s_scan", height = "560px"), plotlyOutput("s_rose", height = "560px")))),
        nav_panel("Other pollutants",
          layout_sidebar(sidebar = sidebar(width = 280,
              radioButtons("s_attr", "Plume attribution", c("Geometry only" = "geom_attrib", "Geometry + chemistry" = "final"), "geom_attrib"),
              note("Plume chemistry: emission ratio to H2S in attributed 2025 plumes x the H2S rate. Inventories: CDPHE",
                   " toxic air contaminants CY2024 (TAC) and NEI 2020. Refinery SO2/NO2/CO come from hot stacks the",
                   " ground monitors do not see. tVOC is isobutylene-equivalent. CCND xylenes look biased high.")),
            intro("H2S anchors every emission estimate in this study for three reasons. It is the pollutant the study set out to",
              " quantify; it is the only pollutant with a reference-grade check (the Birch Street analyzer), which corrects the",
              " sensor readings; and although several known, and possibly unidentified, sources emit H2S, they",
              " are fewer than for traffic pollutants, so a rise in H2S downwind of a modeled source can be tested against it. Carbon monoxide, nitrogen dioxide and the BTEX compounds (benzene, toluene,",
              " ethylbenzene and xylenes) also come from the highways that surround the monitors. When the model estimates those",
              " pollutants directly, it assigns as much to fictitious sources as to the real ones."),
            intro("The fixed monitors therefore cannot separate the facilities' CO, NO2 and BTEX from the highway traffic around them.",
              " Plume chemistry avoids this problem: it measures how much of each pollutant arrives together with H2S inside plumes",
              " attributed to Hite or the refinery, then multiplies that ratio by the source's H2S emission rate. The chart compares",
              " the results with the CDPHE toxic air contaminant inventory for 2024 (TAC) and EPA's 2020 National Emissions Inventory",
              " (NEI). Refinery benzene and toluene fall within about a factor of two of the inventories. Refinery SO2, NO2 and CO fall",
              " far below them, because those come from hot stacks whose plumes rise over the monitors. The chart leaves out Hite CO,",
              " whose ratio to H2S changes threefold between seasons."),
            plotlyOutput("s_chem", height = "430px"), DTOutput("s_chem_tab"))))),
    nav_panel("How the model works", value = "Model", withMathJax(card(card_body(style = "max-width: 1100px;",
        h4("The forward model: a Gaussian plume"),
        p("The model treats each source as a steady point release and asks how much of it reaches each monitor. Downwind of a",
          " source, the plume spreads sideways and vertically, and the concentration across it follows a bell-shaped (Gaussian)",
          " profile. For a source emitting \\(Q\\) grams per second at height \\(H\\), with wind speed \\(u\\), the",
          " concentration at a monitor a distance \\(x\\) downwind, \\(y\\) off the plume centerline and at height \\(z\\) is"),
        p("$$C(x,y,z) = \\frac{Q}{2\\pi\\, u\\, \\sigma_y(x)\\, \\sigma_z(x)}\\,
            \\exp\\!\\left(-\\frac{y^2}{2\\sigma_y^2}\\right)
            \\left[\\exp\\!\\left(-\\frac{(z-H)^2}{2\\sigma_z^2}\\right) + \\exp\\!\\left(-\\frac{(z+H)^2}{2\\sigma_z^2}\\right)\\right]$$"),
        p("The second exponential inside the bracket reflects the plume off the ground. The widths \\(\\sigma_y\\) and",
          " \\(\\sigma_z\\) grow with distance, and how fast they grow depends on how turbulent the air is (the Pasquill class,",
          " below). The monitors sit about 3 m above ground (\\(z = 3\\) m), the Hite sources are treated as ground-level releases",
          " (\\(H = 3\\) m), Suncor as a 20 m release and the asphalt plants at their reported stack heights (24 m and 14 m).",
          " The wind is the regional transport wind from the CM8 vane, with its speed scaled by 1/0.37 to match the Birch Street",
          " anemometer, and speeds below 0.5 m/s are raised to 0.5 m/s. Hite's emissions are split between its main (79%) and",
          " north (21%) areas in proportion to their size."),
        p("For each monitor and each 5-minute step, the model computes the footprint \\(f_{s,t}\\): the concentration, in ppb,",
          " that one gram per second from a source would produce there at that moment. A source upwind and close by gives a large",
          " footprint; a source the wind blows away from gives zero."),
        h4("Pasquill stability classes"),
        p("Pasquill classes describe how vigorously the lower atmosphere mixes. Class A is very unstable (strong sunshine, light",
          " wind, large rising eddies that spread a plume quickly); class D is neutral (overcast or windy); classes E and F are",
          " stable (clear nights with light wind, when the air near the ground barely mixes and a plume stays narrow and",
          " concentrated). The model assigns a class from the wind speed and the time of day, a simplified version of Turner's",
          " scheme that does not use cloud cover:"),
        tags$table(class = "table table-sm", style = "max-width: 700px;",
          tags$thead(tags$tr(tags$th("Conditions"), tags$th("Wind speed"), tags$th("Class used"))),
          tags$tbody(
            tags$tr(tags$td("Daytime (09:00-16:59 MST)"), tags$td("below 2 m/s"), tags$td("A-B (unstable)")),
            tags$tr(tags$td("Daytime"), tags$td("2 to 5 m/s"), tags$td("C (slightly unstable)")),
            tags$tr(tags$td("Daytime"), tags$td("5 m/s or more"), tags$td("D (neutral)")),
            tags$tr(tags$td("Evening, night and early morning (17:00-08:59)"), tags$td("below 3 m/s"), tags$td("E-F (stable)")),
            tags$tr(tags$td("Evening, night and early morning"), tags$td("3 m/s or more"), tags$td("D (neutral)")))),
        p("Because the monitors sit in a built-up area, the plume widths follow Briggs' urban formulas, with \\(x\\) in meters:"),
        tags$table(class = "table table-sm", style = "max-width: 700px;",
          tags$thead(tags$tr(tags$th("Class"), tags$th("\\(\\sigma_y\\) (m)"), tags$th("\\(\\sigma_z\\) (m)"))),
          tags$tbody(
            tags$tr(tags$td("A-B"), tags$td("\\(0.32x(1+0.0004x)^{-1/2}\\)"), tags$td("\\(0.24x(1+0.001x)^{1/2}\\)")),
            tags$tr(tags$td("C"), tags$td("\\(0.22x(1+0.0004x)^{-1/2}\\)"), tags$td("\\(0.20x\\)")),
            tags$tr(tags$td("D"), tags$td("\\(0.16x(1+0.0004x)^{-1/2}\\)"), tags$td("\\(0.14x(1+0.0003x)^{-1/2}\\)")),
            tags$tr(tags$td("E-F"), tags$td("\\(0.11x(1+0.0004x)^{-1/2}\\)"), tags$td("\\(0.08x(1+0.0015x)^{-1/2}\\)")))),
        h4("The inverse step: from concentrations to emission rates"),
        p("The forward model predicts concentrations from a known emission rate; the study runs it backwards. Each monitor's H2S",
          " enhancement \\(c_{s,t}\\) is its reading minus its own background (the 10th percentile over the surrounding 6 hours),",
          " divided by the sensor gain (0.70 for the original low-cost sensors, 1 for the Teledyne T101 analyzers). The",
          " preferred estimate uses only the T101 sites; the original-sensor sites are kept as a sensitivity because their",
          " estimates depend strongly on the background method. For a target source,",
          " the emission rate at monitor \\(s\\) is"),
        p("$$\\hat{Q}_s = \\frac{\\sum_{t \\in D_s} c_{s,t}}{\\sum_{t \\in D_s} f_{s,t}}$$"),
        p("where \\(D_s\\) is every 5-minute step when the monitor sat downwind of the target and the target dominated the",
          " modeled footprint (all other sources together less than 30% of it), with wind of at least 0.8 m/s. The sum keeps the",
          " many downwind periods when no plume arrived, as zeros, so that a few large plumes cannot inflate the estimate; fitting",
          " only the plumes biases the rate several-fold high. The reported rate is the median of \\(\\hat{Q}_s\\) over monitors,",
          " and its range comes from resampling whole days (a day-block bootstrap). A second estimator fits all sources at once by",
          " non-negative least squares on sums binned by wind direction, wind speed and day or night. Each estimate is then",
          " corrected with known-source simulations: a year of synthetic observations with a known Hite rate, realistic wind",
          " error and background is run through the same estimator, and the real estimate is mapped back through that",
          " relation."),
        h4("Dispersion-model uncertainty"),
        p("The Gaussian model above is simple. EPA's AERMOD, run on the same hours with AERMET meteorology and its urban",
          " option, gives {aermod_h} t/yr ({aermod_h_lo} to {aermod_h_hi}), against {gauss_h} ({gauss_h_lo} to {gauss_h_hi}) for the Gaussian model on the same hourly method. Calibrated against its own simulations each model implies about {aa_implied|0} to {gg_implied|0} t/yr, and when one model's",
          " simulations are inverted with the other the implied rate ranges from {cross5_lo} to {cross5_hi} t/yr with the 5-minute configuration and {cross_lo} to {cross_hi} t/yr with the harmonised hourly configuration, so the choice of transport",
          " model remains an important uncertainty: on like-for-like data the Gaussian model gives {gauss_h} and AERMOD {aermod_h} t/yr. Treating every night as neutral instead of stable gives about {neutral_night} t/yr;",
          " AERMET classifies about {night_stable_pct}% of night transport hours as stable or slightly stable, so that case is shown only as a",
          " less-supported sensitivity. These AERMOD runs use a complete 2025 weather record, rebuilt in December 2026. Hourly values are means over each clock hour."),
        h4("Checks on the method"),
        tags$ul(
          tags$li("Fictitious sources at the same distances as Hite receive {pl_p05} to {pl_p95} t/yr with the rolling background",
                  " (5th to 95th percentile; median {pl_median}), but far less with matched crosswind controls",
                  " (median {pl_cw_median}, 95th percentile {pl_cw_p95}) or the joint background model ({pl_gam_median} and {pl_gam_p95}). A real source must clearly",
                  " exceed the placebo range to count as detected; Hite does under every method ({pl_hite_pct|ord} percentile of its own placebo distribution), Suncor and the asphalt plants do not.",
                  " A Suncor-specific test at {sun_pl_n} source-free places at least 1 km from every known source returns a median of {sun_pl_med_lo} to {sun_pl_med_hi} t/yr at distance-matched places",
                  " (95th percentile {sun_pl_p95_lo} to {sun_pl_p95_hi}), against {sun_apparent} for the refinery. In {sun_sim_years} simulated years with Hite at 21 t/yr, the refinery is detected 80% of the time only at about {sun_det} t/yr ({sun_det_lo} to {sun_det_hi});",
                  " a true {sun_apparent} t/yr is detected in {sun_power_pct}% of years, and a joint fit cannot separate the sizes of Hite and the refinery (fitted rates correlate {sun_hite_corr})."),
          tags$li("Birch Street, a reference-grade analyzer about 150 m from CM4, fixes the sensor gain, the timing and the wind speed."),
          tags$li("The native 5-minute data ({hite_native5} t/yr) and a screen that drops traffic plumes ({hite_traffic}) give Hite estimates within",
                  " about 5% of the reference run; the Birch Street analyzer alone (Oct-Dec 2025) gives {hite_birch}.")),
        h4("How monitoring locations help us trace pollution"),
        p("The ten community monitors and Birch Street, spread around the facilities, act like a set of direction finders. When a plume passes, each monitor that",
          " sees it fixes a wedge of possible source locations upwind of it, and each monitor that sits downwind of a location",
          " but stays clean argues against that location. The Plumes page combines these clues for each event into a map of",
          " likely source locations; the same idea, applied to the H2S left over after the modeled sources are removed, points to",
          " the west edge of the Hite plant (the 'Where else?' tab). Monitors on opposite sides of a source, such as CM2 and CM9 to the",
          " south and CM4 and Birch Street to the north-east, give the sharpest fixes; a source seen only from one side, like the area",
          " north-northwest of Hite, can be located in direction but not in distance."))))),
    nav_panel("About and data sources", value = "About",
    card(card_body(
      h4("About this research"),
      tags$ul(
        tags$li(tags$b("Research team and contact: "), "Dr. Priyanka deSouza, University of Colorado Denver (", tags$a(href = "mailto:priyanka.desouza@ucdenver.edu", "priyanka.desouza@ucdenver.edu"), ")."),
        tags$li(tags$b("Funding and conflicts of interest: "), "This research received no funding. The author declares no conflicts of interest."),
        tags$li(tags$b("Status: "), "preliminary findings from an ongoing University of Colorado Denver study. Manuscripts are in preparation and have not yet been peer reviewed."),
        tags$li(tags$b("Study period: "), "community monitors August 2021 to December 2025 (emission estimates use 2025); state mobile laboratories February 2023 to June 2025;",
          " night surveys December 2025 to August 2026; fenceline data 2018 to 2026."),
        tags$li(tags$b("Data providers: "), "the CCND community monitoring network (operated by Onterris/Montrose), the Colorado Department of Public Health and Environment,",
          " EPA, Carbon Mapper, and the facilities' own public reports."),
        tags$li(tags$b("Not a warning service: "), "this website presents historical data. It does not provide real-time air-quality warnings or emergency notifications."),
        tags$li(tags$b("Last updated: "), if (!is.null(UPDATED)) UPDATED else "n/a", ".")),
      h4("What this is"),
      p("An explorer for the data and results behind our analysis of hydrogen sulfide (H2S), benzene and methane from Metro Water",
        " Recovery's Robert W. Hite Treatment Facility, the Suncor refinery, the Phillips 66 Denver terminal and other emitters in",
        " north Denver and Commerce City. Code: ", tags$a(href = "https://github.com/pdez90/sources_emissionsrates", "github.com/pdez90/sources_emissionsrates", target = "_blank"), "."),
      h4("Data"),
      tags$ul(
        tags$li("CCND community network (CM1-CM10; Onterris/Montrose; ", tags$a(href = "https://www.ccnd-air.com/", "www.ccnd-air.com", target = "_blank"), "): published 1-h means of H2S, SO2, NO2, CO, tVOC and",
                " (2025, six sites) BTEX, Aug 2021 - Dec 2025 in this app; emission estimates use the published 5-min H2S steps of",
                " 2025; native 5-min values for 2024-2025 shared by Onterris on request (not in the public build)."),
        tags$li("CDPHE MT GOAT Birch Street: Teledyne T101 H2S at 1 s (shown as 1-min), Oct 2025 - Jun 2026."),
        tags$li("CDPHE mobile laboratories: 1 Hz, Feb 2023 - Jun 2025, inside the study area: 203 sampling days (205 vehicle-days), all",
                " 07:00-17:00 MST (08:00-18:00 local daylight time in summer). Times in this app are MST throughout."),
        tags$li("CDPHE night surveys: four evenings (8 Dec 2025, 9 Mar, 8 Jun, 24 Aug 2026), 1-s H2S, CH4 and air toxics, with",
                " methanethiol from a PTR mass spectrometer (unit-mass data, provisional). Summaries only."),
        tags$li("AERMOD and AERMET (EPA): CM8 on-site wind with Denver airport surface data, 2025, urban option."),
        tags$li("Satellites: ", N_SC, " methane scenes over Hite (EMIT and Tanager, via Carbon Mapper), all without a detected plume."),
        tags$li("Wind: CCND CM8 vane, speed scaled by 1/0.37 to match Birch (regional transport wind)."),
        tags$li("Facilities: Suncor's monthly event reports, community notifications, HB21-1189 fenceline data, EPA Method 325",
                " samplers and enforcement records; Phillips 66 fenceline monitoring, permits and EPA TRI; Metro Water Recovery's",
                " public descriptions of the Hite plant. Health benchmarks from ATSDR, EPA IRIS, CalEPA OEHHA, CARB, WHO and Colorado AQCC",
                " (sources linked on the Health benchmarks page)."),
        tags$li("Map backgrounds are OpenStreetMap tiles and need an internet connection.")),
      h4("Pollutants"),
      p("Hydrogen sulfide (H2S), sulfur dioxide (SO2), nitrogen dioxide (NO2), carbon monoxide (CO), total volatile organic",
        " compounds (tVOC), benzene, toluene, ethylbenzene and xylenes (together, BTEX) at the CCND monitors; H2S, benzene,",
        " toluene, xylenes, trimethylbenzene and hydrogen cyanide (HCN) in the mobile laboratories."),
      h4("Why the model uses these sources"),
      p("The study set out to quantify H2S from the Hite wastewater plant, which earlier mobile and fixed-site measurements",
        " pointed to, and from the Suncor refinery, the largest industrial facility next to the monitors and one of",
        " only a few that report H2S. The model includes only facilities that report H2S to an emission inventory, so it leaves",
        " out the Phillips 66 terminal beside the refinery, which reports none. The TRI table used here gives each of the 35 TRI facilities in the study area its total",
        " releases across all chemicals; most are metal finishers, concrete plants and chemical distributors with no known H2S",
        " emissions. CDPHE's 2024",
        " air toxics report, which does list chemicals, names five facilities in the area with H2S: Suncor (2.3 t/yr), the",
        " cogeneration plant at Hite (1.9 t/yr), the Trumbull asphalt plant (5.4 t/yr), the Denver roofing plant (3.9 t/yr) and",
        " United Asphalts (less than 0.01 t/yr). The model includes the two asphalt and roofing plants, which lie about 3.5 km",
        " west of Hite and together report more H2S than Suncor. The 'Why these sources' tab lists each facility's reported",
        " emissions."),
      h4("Where the source locations come from"),
      p("The two Hite points are the centers of the plant's main (52 ha) and north (14 ha) areas as outlined in OpenStreetMap;",
        " the model splits Hite's emissions between them in proportion to area. Hite does not report to EPA's Toxics Release",
        " Inventory, because publicly owned treatment works are outside it. The Suncor point is its TRI facility coordinate,",
        " and the asphalt plants are at their NEI 2020 coordinates."),
      h4("Important caveats"),
      tags$ul(
        tags$li("Six CCND sites switched to Teledyne T101 analyzers in 2025; the others kept the original sensors, which",
                " read about 0.72 x the plume enhancement that the state T101 at Birch Street measured about 150 m from CM4 (October to December 2025; the two are near each other, not at the same spot). Analyzer start dates follow the network operator's site history:",
                " January 1, 2025 at CM1, CM2, CM6, CM7 and CM10, and April 2, 2025 at CM8."),
        tags$li("The preferred Hite estimate uses only the T101 sites; original-sensor sites are a sensitivity. CM6 (T101)",
                " and CM9 (original sensor) are left out of all estimates: CM6 reported no H2S after September 2025, and CM9",
                " sees an unexplained north-north-west signal."),
        tags$li("The results are working results for a manuscript in preparation and may change. Analysis version: ",
                if (!is.null(SITE)) SITE$numbers_built else "n/a", "."),
        tags$li("Only H2S has a reference check. Other CCND species are shown as published."),
        tags$li("2024 H2S is heavily censored (91% of native 5-min values are zero)."),
        tags$li("CM8 read implausibly high H2S on 20 Feb - 3 Mar 2025 (start-up issue); it is excluded from estimates.")),
      if (PRIVATE) h4("Private data"),
      if (PRIVATE) p("This build contains the Onterris native 5-min data and CDPHE 1-Hz mobile data, which are not public.",
        " Do not deploy it publicly without the data owners' agreement.")
      else p(class = "text-muted", "Public build: the Onterris native 5-min data and the CDPHE 1-Hz mobile record are not included.")))))
)

# ============================== server ==============================
server <- function(input, output, session) {
  site_server(input, output, session)
  investigate_server(input, output, session)
  # ---- Findings ----
  fd <- function(k) { x <- FIND[[k]]; req(x); sig(x) }
  output$f_built <- renderText(if (is.null(FIND)) "not available" else format(FIND$built))
  output$f_objectives <- renderTable(data.table(Objective = c("Find pollution hotspots", "Investigate odor episodes", "Estimate representative emissions",
      "Characterize community concentrations", "Identify individual emitting processes"),
    `Strategy suggested by the results` = c("Targeted mobile monitoring", "Event-triggered and nighttime monitoring",
      "Temporally diverse sampling that keeps non-plume observations", "Continuous monitoring, including stagnant periods",
      "Near-source measurements and better spatial constraints")), striped = TRUE)
  output$f_factorial <- renderDT({ x <- fd("factorial"); DT_(x[, .(transport, sensors = row, background, estimate = Q, lo, hi, calibrated, cal_p05, cal_p95)], n = 25) })
  output$f_cross <- renderDT({ x <- fd("crossmodel"); DT_(x[, .(pairing, slope, intercept, `ratio at 20 t/yr` = ratio20, `real estimate` = real_estimate, `implied rate` = Q_true_implied, p05, p95)]) })
  output$f_stab <- renderDT(DT_(fd("stability"), n = 15))
  output$f_budget <- renderDT({ x <- FIND$budget; req(x); DT_(dcast(x, type + estimator ~ design, value.var = "budget_for_90pct_within50"), n = 10) })
  output$f_obj_all <- renderDT({ x <- fd("objectives"); DT_(x[, .(type, budget, design, within50_q10, med_ratio_q10, within50_cw, capture_top5, P_detect, P_attr_correct)], n = 15) })
  output$f_audit <- renderDT(DT_(fd("audit"), n = 15))
  output$f_suncor <- renderDT(DT_(fd("suncor_peak"), n = 15))
  output$f_avg <- renderDT({ x <- fd("averaging"); DT_(x[, .(`interval (s)` = interval_s, `real: peak encounter` = peak_encounter_mean, `real: zeros-retained (encounter days)` = zeros_retained_mean,
    `sim: chain / true` = sim25_chain_ratio, `sim: zeros-retained / true` = sim25_zr_ratio, `placebo: share with a kept plume` = placebo_share_positive, `plumes kept (real)` = plumes_kept)]) })
  output$f_mt <- renderDT({ x <- fd("methanethiol"); DT_(x[, .(episode = label, start, end, `CH3SH median (ppb)` = mt_median, `CH3SH 1-min max` = mt_max_1min,
    `H2S max (ppb)` = h2s_max_workbook, r = r10, `slope (ppb/ppb)` = slope10)]) })
  output$f_sat <- renderDT(DT_(fd("satellite"), n = 20))
  # ---------- Map ----------
  site_stats <- reactive({
    k <- input$m_sp; t0 <- as.POSIXct(paste(input$m_dr[1], "00:00"), tz = TZ); t1 <- as.POSIXct(paste(input$m_dr[2], "23:59"), tz = TZ)
    d <- ccnd_series(k, CCND, t0, t1, "hourly", input$m_gain)
    if (k == "h2s" && !is.null(B1)) { b <- B1[t >= t0 & t <= t1 & is.finite(h2s)]                       # Birch: hourly means, like CCND
      if (nrow(b)) d <- rbind(d, b[, .(value = mean(h2s), n = .N), by = .(t = as.POSIXct(ceiling(as.numeric(t)/3600)*3600, origin = "1970-01-01", tz = TZ))][n >= 45, .(t, site = "BIRCH", value)]) }
    if (is.null(d) || !nrow(d)) return(NULL)
    s <- d[, .(n_hours = .N, mean = mean(value), p95 = unname(quantile(value, .95)), nz = mean(value > 0)), by = site]
    s[, value := get(input$m_stat)]; merge(SITES, s, by = "site")
  })
  output$m_map <- renderPlotly({
    s <- site_stats(); validate(need(!is.null(s), "No data for this pollutant and period."))
    lab <- c(mean = "mean", p95 = "95th pct", nz = "share > 0")[[input$m_stat]]; u <- if (input$m_stat == "nz") "" else unit_of(input$m_sp)
    p <- plot_ly()
    if (isTRUE(input$m_mob) && !is.null(MOBS$grid) && input$m_sp %in% names(MOBS$grid)) {
      g <- MOBS$grid[is.finite(get(input$m_sp))]; g[, v := get(input$m_sp)]; hi <- quantile(g$v, 0.98)
      p <- add_trace(p, data = g, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, name = "Mobile 200 m mean",
        marker = list(size = 7, opacity = 0.6, color = ~pmin(v, hi), colorscale = "YlOrRd", showscale = FALSE),
        text = ~sprintf("mobile mean %.2f (%d days)", v, days), hoverinfo = "text")
    }
    p <- add_trace(p, data = s, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, text = ~site,
      marker = list(size = 22, color = ~value, colorscale = "Viridis", showscale = TRUE, colorbar = list(title = paste(lab, u))),
      hovertext = ~sprintf("%s<br>%s<br>%s: %.3g %s<br>%d hours", site, instrument, lab, value, u, n_hours), hoverinfo = "text", name = "Monitors")
    if (isTRUE(input$m_fac)) p <- add_facilities(p)
    base_map(add_sources(p), 12.0, list(lat = 39.808, lon = -104.955))
  })
  output$m_tab <- renderDT({ s <- site_stats(); req(s); DT_(sig(s[, .(site, instrument, n_hours, mean, p95, share_above_zero = nz)]), 11) })

  # ---------- Time series ----------
  output$t_plot <- renderPlotly({
    req(length(input$t_sites) > 0 || input$t_birch)
    k <- input$t_sp; t0 <- as.POSIXct(paste(input$t_dr[1], "00:00"), tz = TZ); t1 <- as.POSIXct(paste(input$t_dr[2], "23:59"), tz = TZ)
    days <- as.numeric(difftime(t1, t0, units = "days")); agg <- if (input$t_agg == "auto") (if (days <= 14) "none" else if (days <= 120) "hour" else "day") else input$t_agg
    d <- ccnd_series(k, input$t_sites, t0, t1, input$t_src, input$t_gain)
    if (k == "h2s" && input$t_birch && !is.null(B1)) { b <- B1[t >= t0 & t <= t1 & is.finite(h2s), .(t, site = "BIRCH", value = h2s)]; if (nrow(b)) d <- rbind(d, b) }
    validate(need(!is.null(d) && nrow(d) > 0, "No data for this selection (native 5-min covers 2024-2025 for H2S, SO2, NO2, CO)."))
    d <- aggregate_ts(d, agg); d[, ts := fmt(t)]; setorder(d, site, t)
    p1 <- plot_ly(d, x = ~ts, y = ~value, color = ~site, colors = SITE_COL[unique(d$site)], type = "scattergl", mode = "lines", line = list(width = 1.2)) |>
      layout(yaxis = list(title = paste(label_of(k), unit_of(k))), xaxis = list(type = "date"))
    w <- regional_wind(t0, t1); w <- w[is.finite(wd)]; if (nrow(w) > 20000) w <- w[seq(1, .N, by = ceiling(.N/20000))]
    p2 <- plot_ly(w, x = ~fmt(t), y = ~wd, type = "scattergl", mode = "markers", marker = list(size = 3, color = ~pmin(ws, 6), colorscale = "Blues", showscale = FALSE),
      name = "wind from", showlegend = FALSE, text = ~sprintf("%.0f deg, %.1f m/s", wd, ws), hoverinfo = "text") |>
      layout(xaxis = list(type = "date"), yaxis = list(title = "Wind from (deg)", tickvals = c(0, 90, 180, 270, 360), ticktext = c("N", "E", "S", "W", "N")))
    subplot(p1, p2, nrows = 2, shareX = TRUE, heights = c(0.72, 0.28), titleY = TRUE) |> layout(xaxis = list(title = "", type = "date"), xaxis2 = list(type = "date"), hovermode = "x unified",
      title = list(text = sprintf("Averaging: %s", c(none = "none", hour = "hourly", day = "daily")[[agg]]), font = list(size = 12), x = 0.01))
  })

  # ---------- Patterns ----------
  pat_data <- reactive({
    req(length(input$p_sites) > 0)
    t0 <- as.POSIXct(paste(input$p_dr[1], "00:00"), tz = TZ); t1 <- as.POSIXct(paste(input$p_dr[2], "23:59"), tz = TZ)
    d <- ccnd_series(input$p_sp, input$p_sites, t0, t1, "hourly", input$p_gain); validate(need(!is.null(d) && nrow(d) > 0, "No data for this selection."))
    lt <- d$t - 1800                                                   # center of the averaging hour
    d[, `:=`(hour = as.integer(format(lt, "%H", tz = TZ)), wday = factor(format(lt, "%a", tz = TZ), levels = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")),
             month = as.integer(format(lt, "%m", tz = TZ)))][]
  })
  ylab <- reactive(paste(label_of(input$p_sp), unit_of(input$p_sp)))
  line_by <- function(d, x, xt) plot_ly(d, x = as.formula(paste0("~", x)), y = ~value, color = ~site, colors = SITE_COL[unique(d$site)], type = "scatter", mode = "lines+markers") |>
    layout(xaxis = list(title = xt), yaxis = list(title = ylab()))
  output$p_diurnal <- renderPlotly(line_by(pat_data()[, .(value = mean(value)), keyby = .(site, hour)], "hour", "Hour (MST, hour center)"))
  output$p_week <- renderPlotly(line_by(pat_data()[, .(value = mean(value)), keyby = .(site, wday)], "wday", ""))
  output$p_month <- renderPlotly(line_by(pat_data()[, .(value = mean(value)), keyby = .(site, month)], "month", "Month"))
  output$p_heat <- renderPlotly({ d <- pat_data()[, .(value = mean(value)), keyby = .(month, hour)]
    plot_ly(d, x = ~hour, y = ~month, z = ~value, type = "heatmap", colorscale = "Viridis", colorbar = list(title = unit_of(input$p_sp))) |>
      layout(xaxis = list(title = "Hour (MST)"), yaxis = list(title = "Month", dtick = 1), title = list(text = "Mean over the selected sites", font = list(size = 12))) })
  output$p_rose_plot <- renderPlotly({
    d <- copy(pat_data()); w <- regional_wind(min(d$t) - 3600, max(d$t)); d <- merge(d, w[, .(t, ws, wd)], by = "t")[is.finite(wd) & ws >= input$p_ws]
    validate(need(nrow(d) > 50, "Too few hours with wind."))
    d[, sector := (round(wd/10) %% 36)*10]
    if (input$p_rose == "cpf") { d[, thr := quantile(value, 0.9), by = site]; r <- d[, .(val = mean(value > thr), n = .N), keyby = .(site, sector)] }
    else r <- d[, .(val = mean(value), n = .N), keyby = .(site, sector)]
    r <- r[n >= 10]; ss <- unique(r$site); p <- plot_ly()
    for (s in ss) p <- add_trace(p, data = r[site == s], type = "barpolar", r = ~val, theta = ~sector, name = s, marker = list(color = SITE_COL[[s]], opacity = 0.7),
      text = ~sprintf("%s %d deg: %.3g (n=%d)", site, sector, val, n), hoverinfo = "text")
    layout(p, polar = list(angularaxis = list(rotation = 90, direction = "clockwise", tickvals = c(0, 90, 180, 270), ticktext = c("N", "E", "S", "W"))),
      title = list(text = if (input$p_rose == "cpf") "Chance of a high reading (> site 90th percentile) by wind direction" else paste("Mean", ylab(), "by wind direction"), font = list(size = 12)))
  })

  # ---------- Plumes ----------
  ev_tab <- reactive({ e <- EV[[input$e_set]]$events; req(e)
    e[final %in% input$e_cls & maxdh2s >= input$e_min & nsites >= input$e_nsites][order(-maxdh2s)] })
  output$e_tab <- renderDT({
    e <- ev_tab()[, .(event = ev, start = fmt(t0), end = fmt(t1), sites, n_sites = nsites, peak_ppb = maxdh2s, wind_ms = wspd, p_Hite, p_Refinery = p_Ref, p_other,
      geometry = geom_attrib, final, regime)]
    DT_(sig(e), 8, selection = list(mode = "single", selected = 1))
  })
  sel_ev <- reactive({ i <- input$e_tab_rows_selected; e <- ev_tab(); req(length(i) == 1, nrow(e) >= i); e[i] })
  sel_sites <- reactive({ e <- sel_ev(); EV[[input$e_set]]$sites[ev == e$ev] })
  # suspected source of the selected event: the attributed source (Hite or Suncor), otherwise the most likely cell of
  # the wind-geometry locator
  suspect <- reactive({ e <- sel_ev()
    cand <- c(HiteMain = "Hite (main)", HiteNorth = "Hite (north)", Suncor = "Suncor refinery")
    pc <- sapply(names(cand), function(k) { v <- e[[paste0("p_", k)]]; if (is.null(v) || !is.finite(v)) 0 else v })
    if (e$final %in% c("Hite", "Refinery")) { k <- names(which.max(if (e$final == "Hite") pc[1:2] else pc[3]))
      sr <- SRC[src_id == k]; return(list(lat = sr$lat, lon = sr$lon, name = cand[[k]], how = sprintf("attributed to %s", e$final))) }
    b <- loc()$G[1]; list(lat = b$lat, lon = b$lon, name = "most likely location (wind geometry)", how = sprintf("event classed %s", e$final)) })
  # wind for the animation: Birch Street for the Q4 2025 event set (as in its detection), else the regional CM8 wind
  anim_wind <- function(steps) {
    if (input$e_set == "q4_2025" && !is.null(B1)) {
      b <- B1[t > min(steps) - 900 & t <= max(steps) & is.finite(ws) & is.finite(wd)]
      if (nrow(b)) { b[, `:=`(u = -ws*sin(wd*pi/180), v = -ws*cos(wd*pi/180), tb = as.POSIXct(ceiling(as.numeric(t)/300)*300, origin = "1970-01-01", tz = TZ))]
        a <- b[, .(u = mean(u), v = mean(v)), by = tb]; a <- a[match(as.numeric(steps), as.numeric(tb))]
        return(data.table(t = steps, u = a$u, v = a$v, src = "Birch Street anemometer")) } }
    w <- regional_wind(min(steps) - 900, max(steps)); w <- w[match(as.numeric(steps), as.numeric(t))]
    data.table(t = steps, u = w$u, v = w$v, src = "CCND CM8 vane, speed x 1/0.37")
  }
  output$e_anim <- renderPlotly({
    e <- sel_ev(); sus <- suspect(); t0 <- e$t0 - 3600; t1 <- e$t1 + 3600
    d <- ccnd_series("h2s", CCND, t0, t1, if (input$e_ts == "native5") "native5" else "5min", FALSE)
    validate(need(!is.null(d) && nrow(d) > 0, "No H2S data for this event."))
    if (!is.null(B1)) { b <- B1[t > t0 - 300 & t <= t1 & is.finite(h2s)]
      if (nrow(b)) d <- rbind(d, b[, .(value = mean(h2s)), by = .(t = as.POSIXct(ceiling(as.numeric(t)/300)*300, origin = "1970-01-01", tz = TZ))][, .(t, site = "BIRCH", value)]) }
    steps <- sort(unique(d$t)); if (length(steps) > 90) steps <- steps[seq(1, length(steps), by = ceiling(length(steps)/90))]
    W <- anim_wind(steps); W[, `:=`(wd = wind_from(u, v), ws = sqrt(u^2 + v^2), frame = format(t, "%m-%d %H:%M", tz = TZ))]
    d <- merge(d[t %in% steps], SITES[, .(site, lat, lon)], by = "site"); d[, frame := format(t, "%m-%d %H:%M", tz = TZ)]
    # how directly each monitor sits downwind of the suspected source (1 = on the plume centerline, close by)
    d <- merge(d, W[, .(frame, wd)], by = "frame")
    dx <- (sus$lon - d$lon)*111320*cos(d$lat*pi/180); dy <- (sus$lat - d$lat)*110540
    brg <- (atan2(dx, dy)*180/pi) %% 360; dist <- pmax(sqrt(dx^2 + dy^2), 200)
    d[, down := ifelse(is.finite(wd), exp(-(((wd - brg + 180) %% 360) - 180)^2/(2*20^2))*pmin(1, 1500/dist), 0)]
    cmax <- max(5, quantile(d$value, 0.98, na.rm = TRUE))
    # animated map markers keep their first-frame color, so monitors are split into concentration classes, one trace each
    brk <- c(-Inf, 1, 3, 6, 10, 20, Inf); lab <- c("< 1 ppb", "1-3 ppb", "3-6 ppb", "6-10 ppb", "10-20 ppb", "> 20 ppb")
    ramp <- c("#ffffcc", "#fed976", "#feb24c", "#fd8d3c", "#e31a1c", "#800026")
    d[, cls := cut(value, brk, labels = FALSE)]
    # modeled plume from the suspected source: a fan of points along the downwind direction, widening with distance
    fan <- rbindlist(lapply(seq_len(nrow(W)), function(j) {
      if (!is.finite(W$wd[j])) return(data.table(frame = W$frame[j], lat = sus$lat, lon = sus$lon, op = 0.05, txt = "no wind data"))
      xs <- seq(200, 4000, by = 300); sy <- 0.16*xs*(1 + 0.0004*xs)^-0.5; k <- c(-1.5, -0.75, 0, 0.75, 1.5)
      g <- CJ(x = xs, k = k); g[, y := k*sy[match(x, xs)]]
      dirn <- (W$wd[j] + 180) %% 360; r <- sqrt(g$x^2 + g$y^2); a <- dirn + atan2(g$y, g$x)*180/pi
      p <- dest(sus$lat, sus$lon, a, r)
      data.table(frame = W$frame[j], lat = p$lat, lon = p$lon, op = exp(-g$k^2/2),
                 txt = sprintf("modeled plume from %s<br>wind from %.0f deg at %.1f m/s (%s)", sus$name, W$wd[j], W$ws[j], W$src[j])) }))
    p <- plot_ly() |>
      add_trace(data = fan, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, frame = ~frame,
        marker = list(size = 9, color = "rgba(120,120,120,0.35)"), text = ~txt, hoverinfo = "text", name = "Plume direction from suspected source") |>
      identity()
    frames <- unique(d$frame)
    for (k in seq_along(lab)) {                       # every class needs a row in every frame (an invisible one if empty)
      dk <- d[cls == k]; miss <- setdiff(frames, dk$frame)
      if (length(miss)) dk <- rbind(dk, data.table(frame = miss, site = "", lat = SITES$lat[1], lon = SITES$lon[1], value = NA_real_, down = -1), fill = TRUE)
      dk[, sz := ifelse(down < 0, 0, 8 + 34*down)]; setorder(dk, frame)
      p <- add_trace(p, data = dk, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, frame = ~frame,
        marker = list(size = ~sz, color = ramp[k]), showlegend = FALSE,
        text = ~ifelse(is.na(value), "", sprintf("%s: %.1f ppb<br>downwind of suspected source: %.0f%%", site, value, 100*down)), hoverinfo = "text")
    }
    for (k in seq_along(lab)) p <- add_trace(p, data = data.table(lat = 0, lon = 0), type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon,
      marker = list(size = 12, color = ramp[k]), name = paste("Monitor H2S", lab[k]), hoverinfo = "none", inherit = FALSE)   # legend entries
    p <- p |>
      add_trace(data = data.table(lat = sus$lat, lon = sus$lon), type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon,
        marker = list(size = 30, color = "rgba(0,0,0,0.85)"), text = sprintf("Suspected source: %s (%s)", sus$name, sus$how), hoverinfo = "text",
        name = paste("Suspected source:", sus$name), inherit = FALSE) |>
      identity()
    base_map(add_sources(p), 12.0, list(lat = 39.808, lon = -104.945)) |>
      animation_opts(frame = 350, transition = 0, redraw = TRUE) |>
      animation_slider(currentvalue = list(prefix = "MST ", font = list(size = 13)))
  })
  phit <- function(dA, d) 0.85*exp(-dA^2/(2*20^2))*pmin(1, 2000/d) + 0.03
  loc <- reactive({
    e <- sel_ev(); s <- sel_sites(); tc <- e$t0 + (e$t1 - e$t0)/2
    G <- CJ(lat = seq(39.765, 39.865, by = 0.002), lon = seq(-105.02, -104.865, by = 0.0025))
    wc <- regional_wind(tc - 1800, tc + 1800); wd_c <- if (nrow(wc)) wind_from(mean(wc$u, na.rm = TRUE), mean(wc$v, na.rm = TRUE)) else NA
    ws <- c(t0 = e$t0 - 2700, t1 = e$t1 + 2700); had <- colSums(is.finite(H5$h2s[H5$t >= ws[1] & H5$t <= ws[2], , drop = FALSE])) > 0
    seen <- unique(s$site); cand <- c(names(had)[had], if (input$e_set == "q4_2025") "BIRCH")
    ll <- numeric(nrow(G))
    for (st in union(seen, cand)) { si <- SITES[site == st]; if (!nrow(si)) next
      dx <- (G$lon - si$lon)*111320*cos(si$lat*pi/180); dy <- (G$lat - si$lat)*110540
      brg <- (atan2(dx, dy)*180/pi) %% 360; dist <- pmax(sqrt(dx^2 + dy^2), 100)
      if (st %in% seen) { w <- s[site == st][which.max(dh2s)]$wfrom; ll <- ll + log(phit(abs(((brg - w + 180) %% 360) - 180), dist)) }
      else if (is.finite(wd_c)) ll <- ll + log(1 - phit(abs(((brg - wd_c + 180) %% 360) - 180), dist)) }
    G[, post := exp(ll - max(ll))][, post := post/sum(post)]
    setorder(G, -post); G[, cum := cumsum(post)]; G[, keep := cum <= 0.9 | seq_len(.N) == 1]
    list(G = G, seen = seen, silent = setdiff(cand, seen))
  })
  output$e_loc <- renderPlotly({ L <- loc(); g <- L$G[keep == TRUE]
    p <- plot_ly(g, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 9, color = ~post, colorscale = "YlOrRd", opacity = 0.65,
      showscale = FALSE), text = ~sprintf("%.3f, %.3f<br>share of probability %.2f%%", lat, lon, 100*post), hoverinfo = "text", name = "Likely source area (90%)") |>
      add_trace(data = SITES[site %in% L$seen], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 14, color = "#d62728"),
        text = ~site, hoverinfo = "text", name = "Saw the plume", inherit = FALSE) |>
      add_trace(data = SITES[site %in% L$silent], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 11, color = "gray"),
        text = ~site, hoverinfo = "text", name = "Stayed clean", inherit = FALSE)
    base_map(add_sources(p), 11.8, list(lat = 39.812, lon = -104.945)) })
  output$e_loc_tab <- renderDT({ L <- loc(); b <- L$G[1]
    d <- SRC[, .(source, distance_km = round(sqrt(((lon - b$lon)*111320*cos(lat*pi/180))^2 + ((lat - b$lat)*110540)^2)/1000, 2))][order(distance_km)]
    d <- rbind(data.table(source = sprintf("Most likely cell: %.3f, %.3f", b$lat, b$lon), distance_km = NA), d)
    DT_(d, 10) })
  output$e_map <- renderPlotly({
    s <- merge(sel_sites(), SITES, by = "site"); req(nrow(s) > 0)
    ln <- rbindlist(lapply(seq_len(nrow(s)), function(j) { d <- dest(s$lat[j], s$lon[j], s$wfrom[j], 4000)
      data.table(site = s$site[j], lat = c(s$lat[j], d$lat, NA), lon = c(s$lon[j], d$lon, NA)) }))
    silent <- SITES[!site %in% s$site]
    p <- plot_ly() |>
      add_trace(data = ln, type = "scattermapbox", mode = "lines", lat = ~lat, lon = ~lon, line = list(width = 3, color = "#d62728"), name = "Upwind from site", hoverinfo = "none") |>
      add_trace(data = silent, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 10, color = "gray"), name = "Did not see it",
        text = ~site, hoverinfo = "text") |>
      add_trace(data = s, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, text = ~site,
        marker = list(size = ~pmin(10 + 2*dh2s, 40), color = "#d62728"), name = "Saw the plume",
        hovertext = ~sprintf("%s peak +%.1f ppb at %s<br>wind from %.0f deg, %.1f m/s", site, dh2s, fmt(tpeak), wfrom, wspd), hoverinfo = "text")
    base_map(add_sources(p), 12.2)
  })
  output$e_ts_plot <- renderPlotly({
    e <- sel_ev(); t0 <- e$t0 - 3*3600; t1 <- e$t1 + 3*3600
    d <- ccnd_series("h2s", CCND, t0, t1, input$e_ts, FALSE); validate(need(!is.null(d), "No H2S data (native 5-min only for 2024-2025)."))
    if (!is.null(B1)) { b <- B1[t >= t0 & t <= t1 & is.finite(h2s), .(t, site = "BIRCH", value = h2s)]; if (nrow(b)) d <- rbind(d, b) }
    saw <- sel_sites()$site; d[, ts := fmt(t)]; d[, w := ifelse(site %in% saw, 2.5, 1)]
    p <- plot_ly()
    for (s in unique(d$site)) p <- add_trace(p, data = d[site == s], x = ~ts, y = ~value, type = "scatter", mode = "lines", name = s,
      line = list(color = SITE_COL[[s]], width = if (s %in% saw) 2.5 else 0.8, dash = if (s %in% saw) "solid" else "dot"))
    layout(p, yaxis = list(title = "H2S (ppb)"), xaxis = list(title = "", type = "date"),
      shapes = list(list(type = "rect", xref = "x", yref = "paper", x0 = fmt(e$t0), x1 = fmt(e$t1), y0 = 0, y1 = 1, fillcolor = "rgba(214,39,40,0.08)", line = list(width = 0))))
  })
  output$e_post <- renderPlotly({ e <- sel_ev()
    d <- data.table(source = c("Hite main", "Hite north", "Suncor", "Other"), p = c(e$p_HiteMain, e$p_HiteNorth, e$p_Suncor, e$p_other))
    plot_ly(d, x = ~p, y = ~reorder(source, p), type = "bar", orientation = "h", marker = list(color = "#2c7fb8")) |>
      layout(xaxis = list(title = "Probability from wind geometry", range = c(0, 1)), yaxis = list(title = ""),
        title = list(text = sprintf("final: %s (chem. log-LR %.1f)", e$final, e$chem_llr), font = list(size = 12))) })
  output$e_sites <- renderDT({ s <- sel_sites()
    cols <- intersect(c("site", "tpeak", "dh2s", "wfrom", "wspd", "dso2", "dno2", "dco", "dtvoc", "dbenz", "dtol", "dxyl", "dang_HiteMain", "dang_Suncor", "dang_P66"), names(s))
    s <- s[, ..cols]; s[, tpeak := fmt(tpeak)]
    setnames(s, cols, sub("^dang_", "angle to ", sub("^d(so2|no2|co|tvoc|benz|tol|xyl|h2s)$", "+\\1", cols))); DT_(sig(s), 10) })

  # ---------- Sources & emissions ----------
  output$s_est <- renderDT({ e <- RES$estimates; req(e)
    pick <- function(pa, tg, rg, pe = NA, ge = NA) { x <- e[part == pa & target == tg & regime == rg]; if (!is.na(pe)) x <- x[period == pe]; if (!is.na(ge)) x <- x[geometry == ge]; x[1] }
    rows <- list(
      list("2025, transport (primary)", pick("B_cm8wind", "Hite", "transport", "2025"), pick("B_cm8wind", "Refinery", "transport", "2025"), pick("B_cm8wind", "Asphalt", "transport", "2025")),
      list("2025, all hours", pick("B_cm8wind", "Hite", "all", "2025"), pick("B_cm8wind", "Refinery", "all", "2025"), pick("B_cm8wind", "Asphalt", "all", "2025")),
      list("2025, native 5-min", pick("C_native5min", "Hite", "transport", "2025"), pick("C_native5min", "Refinery", "transport", "2025")),
      list("Q4 2025, Birch wind", pick("A_Q4_2025_birchwind", "Hite", "transport", ge = "split"), pick("A_Q4_2025_birchwind", "Refinery", "transport")),
      list("2024 (heavily censored)", pick("B_cm8wind", "Hite", "transport", "2024"), pick("B_cm8wind", "Refinery", "transport", "2024")))
    f <- function(x) if (is.null(x) || is.na(x$site_median)) "" else if (is.na(x$ci_lo)) sprintf("%.1f", x$site_median) else sprintf("%.1f (%.1f-%.1f)", x$site_median, x$ci_lo, x$ci_hi)
    d <- rbindlist(lapply(rows, function(r) data.table(estimate = r[[1]], Hite = f(r[[2]]), `Suncor refinery` = f(r[[3]]), `Asphalt plants` = if (length(r) > 3) f(r[[4]]) else "")))
    d <- rbind(d, data.table(estimate = "Reported, CDPHE TAC 2024", Hite = "1.9 (cogeneration only)", `Suncor refinery` = "2.3", `Asphalt plants` = "9.3"))
    DT_(d, 10) })
  output$s_inv <- renderDT({ b <- RES$bottomup; req(b)
    lab <- c(Hite = "Hite (Metro Water Recovery; includes ENGIE cogeneration)", Suncor = "Suncor refinery", P66 = "Phillips 66 terminal",
             Trumbull = "Trumbull asphalt plant (Owens Corning)", DenverRoofing = "Denver roofing plant (Owens Corning)")
    b <- b[source %in% names(lab)]; b[, col := paste(full_name(sp), ifelse(inventory == "NEI 2020", "NEI", "TAC"))]
    b[sp == "no2", col := "Nitrogen oxides as NO2 (NOx), NEI"]; b[sp == "tvoc", col := "Volatile organic compounds (VOC), NEI"]
    w <- dcast(b, source ~ col, value.var = "tpy", fun.aggregate = sum)
    keep <- c("source", "Hydrogen sulfide (H2S) TAC", "Hydrogen sulfide (H2S) NEI", "Sulfur dioxide (SO2) NEI", "Nitrogen oxides as NO2 (NOx), NEI",
              "Carbon monoxide (CO) NEI", "Volatile organic compounds (VOC), NEI", "Benzene TAC", "Toluene TAC", "Xylenes TAC")
    w <- w[, intersect(keep, names(w)), with = FALSE]
    ua <- if (!is.null(FAC)) FAC[grepl("United Asphalts", name)]$tac_h2s_tpy else numeric(0)
    if (length(ua)) w <- rbind(w, data.table(source = "UnitedAsphalts", `Hydrogen sulfide (H2S) TAC` = ua[1]), fill = TRUE)
    lab <- c(lab, UnitedAsphalts = "United Asphalts")
    dec <- c(Hite = "Modeled: the study target; the cogeneration plant reports H2S, and process H2S is not inventoried",
             Suncor = "Modeled: reports H2S to both inventories", Trumbull = "Modeled: reports 5.4 t/yr of H2S",
             DenverRoofing = "Modeled: reports 3.9 t/yr of H2S", P66 = "Not modeled: reports no H2S",
             UnitedAsphalts = "Not modeled: reports less than 0.01 t/yr of H2S")
    w[, decision := dec[source]]; w[, source := lab[source]]; w <- w[match(lab, source)][!is.na(source)]
    for (j in setdiff(names(w), c("source", "decision"))) set(w, i = which(w[[j]] == 0), j = j, value = NA)
    setcolorder(w, c("source", "decision")); setnames(w, "source", "facility"); DT_(sig(w), 10) })
  output$s_checks <- renderDT({ ts <- RES$traffic; mp <- RES$key$multipollutant_2025; pc <- RES$key$plume_chemistry_2025
    d <- data.table(check = character(), value = character())
    if (!is.null(ts)) { nl <- ts[screen == "none" & grepl("^Null", source)]
      d <- rbind(d, data.table(check = c("Null points (fictitious sources), H2S t/yr", "Hite after traffic screen", "Refinery after traffic screen"),
        value = c(paste(sprintf("%s %.1f", nl$source, nl$tpy), collapse = ", "), sprintf("%.1f", ts[screen == "traffic" & source == "Hite"]$tpy), sprintf("%.1f", ts[screen == "traffic" & source == "Refinery"]$tpy)))) }
    if (!is.null(pc)) d <- rbind(d, data.table(check = "Suncor H2S implied by its TAC benzene + plume ratio", value = sprintf("%.1f t/yr", pc$refinery_h2s_implied_by_tac_benz)))
    if (!is.null(RES$key$invert_2024_2025)) { k <- RES$key$invert_2024_2025
      d <- rbind(d, data.table(check = "2025 Hite: T101 sites vs original-sensor sites", value = sprintf("%.1f vs %.1f", k$hite_2025_transport_t101_sites, k$hite_2025_transport_orig_sensor_sites))) }
    DT_(d, 10) })
  output$s_scan <- renderPlotly({ g <- RES$scan; req(g); g <- g[set == input$s_set & dSSE_rel > 0.1]
    p <- plot_ly(g, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 11, color = ~dSSE_rel, colorscale = "YlOrRd", opacity = 0.75,
      showscale = TRUE, colorbar = list(title = "fit gain")), text = ~sprintf("%.3f, %.3f<br>fit gain %.2f<br>extra source %.1f t/yr", lat, lon, dSSE_rel, Q_tpy), hoverinfo = "text", name = "Scan")
    p <- add_trace(p, data = SITES, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, text = ~site,
      marker = list(size = 9, color = "#1f78b4"), name = "Monitors", hoverinfo = "text", inherit = FALSE)
    base_map(add_sources(add_facilities(p)), 11.3, list(lat = 39.82, lon = -104.95)) })
  output$s_rose <- renderPlotly({ r <- RES$roses; req(r); r <- r[site == input$s_rose_site & n >= 100]
    plot_ly(r, type = "barpolar", r = ~pmax(resid, 0), theta = ~sector, marker = list(color = "#d62728", opacity = 0.75), text = ~sprintf("%d deg: obs %.2f, unexplained %.2f ppb (n=%d)", sector, obs, resid, n), hoverinfo = "text") |>
      layout(polar = list(angularaxis = list(rotation = 90, direction = "clockwise", tickvals = c(0, 90, 180, 270), ticktext = c("N", "E", "S", "W"))),
        title = list(text = paste(input$s_rose_site, ": H2S not explained by Hite + refinery (ppb)"), font = list(size = 12))) })
  chem <- reactive({ pc <- RES$plume_chem; req(pc); pc[attribution == input$s_attr] })
  output$s_chem <- renderPlotly({ d <- chem()[species != "co" | source == "Refinery"]
    long <- rbind(d[, .(source, species, what = "Measured (plume chemistry)", v = tpy, lo = tpy_lo, hi = tpy_hi)],
                  d[is.finite(`CDPHE TAC 2024`), .(source, species, what = "CDPHE TAC 2024", v = `CDPHE TAC 2024`, lo = NA, hi = NA)],
                  d[is.finite(`NEI 2020`), .(source, species, what = "NEI 2020", v = `NEI 2020`, lo = NA, hi = NA)])
    long <- long[v > 1e-3]; long[, x := paste(source, full_name(species), sep = ": ")]
    xs <- unique(long$x); m <- long[what == "Measured (plume chemistry)"]
    plot_ly() |>
      add_trace(data = m, x = ~x, y = ~v, type = "bar", name = "Measured (plume chemistry)", marker = list(color = "#7570b3"),
        error_y = list(type = "data", symmetric = FALSE, array = m$hi - m$v, arrayminus = m$v - m$lo, color = "#333333")) |>
      add_trace(data = long[what == "CDPHE TAC 2024"], x = ~x, y = ~v, type = "bar", name = "CDPHE TAC 2024", marker = list(color = "#d95f02")) |>
      add_trace(data = long[what == "NEI 2020"], x = ~x, y = ~v, type = "bar", name = "NEI 2020", marker = list(color = "#1b9e77")) |>
      layout(yaxis = list(title = "t/yr", type = "log"), xaxis = list(title = "", categoryorder = "array", categoryarray = xs), barmode = "group") })
  output$s_chem_tab <- renderDT({ d <- chem()[, .(source, species = full_name(species), events = n_events, ratio_to_H2S = ratio_ppb_per_ppb, t_per_yr = tpy, low = tpy_lo, high = tpy_hi,
    TAC_2024 = `CDPHE TAC 2024`, NEI_2020 = `NEI 2020`, H2S_implied_by_TAC = implied_h2s_from_TAC)]; DT_(sig(d), 16) })

  # ---------- Mobile ----------
  observe({ if (!is.null(MOB)) { dd <- sort(unique(MOB$day), decreasing = TRUE); updateSelectInput(session, "mo_day", choices = as.character(dd), selected = as.character(dd[1])) } })
  output$mo_grid <- renderPlotly({ g <- MOBS$grid; validate(need(!is.null(g), "Mobile data not loaded.")); k <- input$mo_gsp; g <- g[is.finite(get(k))]; g[, v := get(k)]
    hi <- quantile(g$v, 0.98); lo <- quantile(g$v, 0.02)
    p <- plot_ly(g, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 9, color = ~pmin(pmax(v, lo), hi), colorscale = "YlOrRd", opacity = 0.8,
      showscale = TRUE, colorbar = list(title = "ppb")), text = ~sprintf("%.2f ppb<br>%d s, %d days", v, n_seconds, days), hoverinfo = "text", name = "200 m cells")
    p <- add_trace(p, data = SITES, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, text = ~site,
      marker = list(size = 9, color = "#1f78b4"), name = "Monitors", hoverinfo = "text", inherit = FALSE)
    base_map(add_sources(p), 11.8) })
  drive <- reactive({ req(MOB, input$mo_day); d <- MOB[day == as.Date(input$mo_day)]; k <- input$mo_sp; d <- d[is.finite(get(k))][order(t)]
    validate(need(nrow(d) > 0, "No readings of this pollutant on this day.")); d[, raw := get(k)]
    n <- max(1, if (is.null(input$mo_smooth)) 30 else input$mo_smooth); d[, v := if (n > 1) frollmean(raw, n, align = "center", na.rm = TRUE) else raw]; d[is.na(v), v := raw]; d })
  output$mo_map <- renderPlotly({ d <- drive(); k <- input$mo_sp; dd <- d[seq(1, .N, by = 2)]
    rng <- quantile(d$v, c(0.02, 0.98)); p <- plot_ly(dd, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon,
      marker = list(size = 6, color = ~pmin(pmax(v, rng[1]), rng[2]), colorscale = "YlOrRd", cmin = rng[1], cmax = rng[2], showscale = TRUE, colorbar = list(title = "ppb")),
      text = ~sprintf("%s<br>%.2f ppb", fmt(t), v), hoverinfo = "text", name = "Mobile")
    if (k %in% names(H)) { t0 <- min(d$t); t1 <- max(d$t) + 3600; c <- ccnd_series(k, CCND, t0, t1, "hourly", FALSE)
      if (!is.null(c) && nrow(c)) { c <- merge(c[, .(v = mean(value)), by = site], SITES, by = "site")
        p <- add_trace(p, data = c, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, text = ~site, inherit = FALSE,
          marker = list(size = 20, color = ~pmin(pmax(v, rng[1]), rng[2]), colorscale = "YlOrRd", cmin = rng[1], cmax = rng[2], line = list(color = "black", width = 2)),
          hovertext = ~sprintf("%s: CCND mean %.2f ppb during drive", site, v), hoverinfo = "text", name = "CCND during drive") } }
    base_map(add_sources(p), 12) })
  output$mo_ts <- renderPlotly({ d <- drive(); d[, ts := fmt(t)]
    w <- regional_wind(min(d$t) - 1800, max(d$t)); ttl <- if (nrow(w)) sprintf("Wind from %.0f deg, %.1f m/s (mean)", wind_from(mean(w$u, na.rm = TRUE), mean(w$v, na.rm = TRUE)), mean(w$ws, na.rm = TRUE)) else ""
    plot_ly(d, x = ~ts, y = ~raw, type = "scattergl", mode = "lines", line = list(width = 0.6, color = "#fdbb84"), name = "1 Hz") |>
      add_trace(y = ~v, line = list(width = 1.6, color = "#d95f02"), name = "smoothed") |>
      layout(yaxis = list(title = paste(label_of(input$mo_sp), "(ppb)")), xaxis = list(title = "", type = "date"), title = list(text = ttl, font = list(size = 12))) })
  cmp <- reactive({ ps <- MOBS$passes; validate(need(!is.null(ps), "Mobile passes not loaded.")); k <- input$mo_csp; f <- paste0(input$mo_fix, "_", k)
    validate(need(f %in% names(ps), "No fixed-site values for this pollutant / source."))
    ps <- ps[is.finite(get(k)) & is.finite(get(f))]; ps[, `:=`(mob = get(k), fix = get(f))]; validate(need(nrow(ps) > 3, "Too few paired passes.")); ps })
  output$mo_scatter <- renderPlotly({ d <- cmp(); mx <- max(c(d$mob, d$fix))
    plot_ly(d, x = ~fix, y = ~mob, color = ~site, colors = SITE_COL[unique(d$site)], type = "scatter", mode = "markers", text = ~sprintf("%s %s<br>%d s", site, t0, n), hoverinfo = "text+x+y") |>
      add_trace(x = c(0, mx), y = c(0, mx), type = "scatter", mode = "lines", line = list(color = "gray", dash = "dash"), name = "1:1", inherit = FALSE) |>
      layout(xaxis = list(title = "Fixed site (ppb)"), yaxis = list(title = "Mobile pass mean (ppb)")) })
  output$mo_pub_cmp <- renderDT({ d <- copy(RES$mobile_cmp); req(d); d[, species := full_name(species)]; DT_(sig(d), 10) })
  output$mo_pub_site <- renderDT({ d <- copy(RES$mobile_site); req(d); d[, species := full_name(species)]; DT_(sig(d), 10) })
  output$mo_pub_desc <- renderDT({ d <- copy(RES$desc_mobile); req(d); d[, species := full_name(species)]; DT_(sig(d), 20) })
  output$mo_cmp <- renderDT({ d <- cmp()
    s <- d[, .(passes = .N, mobile_median = median(mob), fixed_median = median(fix), spearman = if (.N > 4) cor(mob, fix, method = "spearman") else NA_real_), by = site]
    s <- rbind(s, d[, .(site = "All", passes = .N, mobile_median = median(mob), fixed_median = median(fix), spearman = cor(mob, fix, method = "spearman"))]); DT_(sig(s), 12) })
}

ui <- fill_numbers(ui)   # {id} in the text becomes the number from site_numbers.R (see site_pages.R)
shinyApp(ui, server)
