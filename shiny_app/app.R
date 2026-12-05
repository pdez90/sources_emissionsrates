# North Denver H2S explorer: CCND community network, CDPHE Birch Street, CDPHE mobile labs, and the emission
# estimates from the sources_emissionsrates pipeline.  Data: shiny_app/data/*.rds (built by prep_app_data.R).
# PRIVATE: the data folder holds Onterris native 5-min data and CDPHE 1-Hz mobile data. Run locally.
library(shiny); library(bslib); library(plotly); library(DT); library(data.table)

TZ <- "Etc/GMT+7"                                     # fixed MST, as in the pipeline
# private build (data/, git-ignored) if present, otherwise the public build (public_data/, committed)
DATA <- Find(function(d) file.exists(file.path(d, "meta.rds")), c("data", file.path("shiny_app", "data"), "public_data", file.path("shiny_app", "public_data")))
ld <- function(f) { p <- file.path(DATA, f); if (file.exists(p)) readRDS(p) else NULL }
META <- ld("meta.rds"); H <- ld("ccnd_hourly.rds"); H5 <- ld("ccnd_h2s_5min.rds"); WR <- ld("wind_regional.rds")
N5 <- ld("ccnd_native5.rds"); B1 <- ld("birch_1min.rds"); EV <- ld("events.rds"); RES <- ld("results.rds")
MOB <- ld("mobile_1hz.rds"); MOBS <- ld("mobile_summary.rds")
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
base_map <- function(p, zoom = 12, center = CENTER) layout(p, mapbox = list(style = "open-street-map", zoom = zoom, center = center), margin = list(l = 0, r = 0, t = 0, b = 0), legend = list(x = 0.01, y = 0.99))
# sources drawn as rings (black disc, white centre) so they stand apart from the filled monitor circles
SRC_COL <- c("#b2182b", "#f4a582", "#2166ac", "#7b3294", "#1a9850", "#a6d96a")[seq_len(nrow(SRC))]
if (!"where" %in% names(SRC)) SRC[, where := ""]
add_sources <- function(p) {                          # each modelled source: a coloured ring with its own legend entry
  for (j in seq_len(nrow(SRC))) p <- p |>
    add_trace(data = SRC[j], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 20, color = SRC_COL[j]),
      name = SRC$source[j], legendgroup = "src", hovertext = ~paste0("<b>", source, "</b> (modelled source)<br>", where), hoverinfo = "text", inherit = FALSE) |>
    add_trace(data = SRC[j], type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 9, color = "white"),
      showlegend = FALSE, hoverinfo = "none", inherit = FALSE)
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
sig <- function(d) { d <- copy(d); for (j in names(d)) if (is.numeric(d[[j]])) set(d, j = j, value = signif(d[[j]], 3)); d }

# ============================== UI ==============================
ui <- page_navbar(
  title = "North Denver H2S explorer", theme = bs_theme(version = 5, bootswatch = "flatly"), fillable = FALSE,
  nav_panel("Map",
    layout_sidebar(sidebar = sidebar(width = 300,
        selectInput("m_sp", "Pollutant", SP_CHOICES, "h2s"),
        dateRangeInput("m_dr", "Period", dr_default[1], dr_default[2], min = "2021-08-16", max = "2026-06-30"),
        radioButtons("m_stat", "Statistic", c("Mean" = "mean", "95th percentile" = "p95", "Share of hours > 0" = "nz"), "mean"),
        checkboxInput("m_gain", "Correct H2S for sensor gain", TRUE),
        checkboxInput("m_fac", "Show other permitted facilities (EPA TRI, CDPHE H2S reports)", TRUE),
        if (!is.null(MOBS$grid)) checkboxInput("m_mob", "Overlay mobile 200 m grid means", FALSE),
        note("CCND values are the published 1-h means. Gain correction divides the original sensors by 0.70 (from the",
             " CM4-Birch collocation); T101 sites from 2025 are not corrected. Birch is shown for H2S from Oct 2025.")),
      intro("This map shows the ten CCND community monitors (CM1 to CM10), the CDPHE reference monitor at Birch Street, and the",
        " emission sources in the model, drawn as coloured rings and named in the legend: the main and north areas of Metro Water",
        " Recovery's Robert W. Hite Treatment Facility, the Suncor refinery and two Owens Corning asphalt plants west of",
        " Hite. Grey points mark other facilities in EPA's Toxics Release Inventory (TRI) and orange points",
        " mark facilities that reported H2S to CDPHE for 2024; the 'Why these sources' tab under Sources & emissions explains the",
        " choice. Each monitor takes the colour of the statistic",
        " you choose for the selected pollutant and period, and the table below lists the same values. The gain correction divides",
        " readings from the original low-cost sensors by 0.70, because a side-by-side comparison with the Birch Street analyzer",
        " showed that they capture about 70% of a plume. Hover over any point to see its name."),
      card(full_screen = TRUE, card_header("Sites and sources"), plotlyOutput("m_map", height = "560px")),
      card(card_header("Site statistics"), DTOutput("m_tab")))),
  nav_panel("Time series",
    layout_sidebar(sidebar = sidebar(width = 300,
        selectInput("t_sp", "Pollutant", SP_CHOICES, "h2s"),
        selectizeInput("t_sites", "Sites", CCND, c("CM4", "CM8", "CM10"), multiple = TRUE),
        dateRangeInput("t_dr", "Period", as.Date("2025-10-01"), as.Date("2025-10-31"), min = "2021-08-16", max = "2026-06-30"),
        radioButtons("t_src", "CCND data", TS_SRC, "hourly"),
        radioButtons("t_agg", "Average to", c("Automatic" = "auto", "None" = "none", "Hour" = "hour", "Day" = "day"), "auto"),
        checkboxInput("t_gain", "Correct H2S for sensor gain", FALSE),
        checkboxInput("t_birch", "Add Birch Street (H2S, 1-min, Oct 2025 on)", TRUE),
        note("Automatic averaging: none up to 14 days, hourly up to 120 days, daily beyond. The lower panel is the",
             " regional transport wind (CM8 x 1/0.37): direction the wind blows from, coloured by speed.")),
      intro("Plot any pollutant at any set of monitors over time. Short periods show every value; longer periods are averaged",
        " to hourly or daily means so that the chart stays readable. The lower panel shows the direction the regional wind blew",
        " from, shaded by speed, so you can see where the air came from when concentrations rose. A spike at CM8 with wind from",
        " the southwest, for example, points back toward Hite. Birch Street, a reference-grade analyzer, adds an independent",
        " check from October 2025 onward."),
      card(full_screen = TRUE, plotlyOutput("t_plot", height = "620px")))),
  nav_panel("Patterns",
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
      navset_card_tab(full_screen = TRUE,
        nav_panel("Diurnal", plotlyOutput("p_diurnal", height = "460px")),
        nav_panel("Weekday", plotlyOutput("p_week", height = "460px")),
        nav_panel("Monthly", plotlyOutput("p_month", height = "460px")),
        nav_panel("Hour x month", plotlyOutput("p_heat", height = "460px")),
        nav_panel("Pollution roses", plotlyOutput("p_rose_plot", height = "560px"))))),
  nav_panel("Plumes",
    layout_sidebar(sidebar = sidebar(width = 300,
        radioButtons("e_set", "Event set", c("2025, CCND (CM8 wind)" = "2025", "Q4 2025, CCND + Birch (Birch wind)" = "q4_2025"), "2025"),
        checkboxGroupInput("e_cls", "Attribution", c("Hite", "Refinery", "ambiguous", "other/local", "stagnation"), c("Hite", "Refinery")),
        sliderInput("e_min", "Minimum peak H2S enhancement (ppb)", 0, 30, 2, 1),
        sliderInput("e_nsites", "Minimum sites", 1, 10, 1, 1),
        radioButtons("e_ts", "H2S shown", EV_SRC, "5min"),
        note("Select a row to see the plume. Lines on the map run upwind from each site that saw the plume, along the",
             " regional wind at its peak; where they converge is where the air came from. 'final' combines geometry and",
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
        card(card_header("Sites that saw it: co-pollutants (enhancement over the 35 min around the peak)"), DTOutput("e_sites"))))),
  nav_panel("Sources & emissions",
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
        h5("Reported emissions of candidate facilities (t/yr) and the model's decision"), DTOutput("s_inv")),
      nav_panel("H2S emission rates",
        intro("The model estimates each source's H2S emissions by comparing what the monitors measured with what a Gaussian",
          " plume model predicts for a known emission rate. It uses every period when a monitor sat downwind of the source,",
          " including the many periods without a plume, so that a few large plumes do not inflate the result. Hite emits about",
          " 21 tonnes a year in 2025, roughly 11 times the only H2S reported for the site. The Suncor refinery comes to about",
          " 7 tonnes a year, but fictitious sources placed where nothing is known to emit receive 5 to 19 tonnes a year from the",
          " same method, so the refinery figure is best read as an upper bound. The two asphalt plants come to about 19 tonnes a",
          " year by this method and 22 by a joint fit of all sources, about twice the 9.3 they report. They sit 2.4 to 9 km from",
          " the monitors, at the edge of what the method can resolve, and the ratio figure matches the largest fictitious-source",
          " value, so the measurements cannot pin down how much they emit."),
        layout_columns(col_widths = c(6, 6),
          card(card_header("Estimates (t/yr)"), DTOutput("s_est")),
          card(card_header("Checks"), DTOutput("s_checks"))),
        note("Zeros-retained ratio: total observed enhancement / total modelled footprint over every downwind period,",
             " median over sites, day-block bootstrap range. Null points are fictitious sources with no known emissions;",
             " an estimate that does not clearly exceed them is not distinguishable from background.")),
      nav_panel("Where else? (source scan)",
        layout_sidebar(sidebar = sidebar(width = 280,
            radioButtons("s_set", "Sites used", c("All" = "all", "Without CM9" = "no_cm9", "Without CM6 and CM9" = "no_cm6_cm9"), "no_cm6_cm9"),
            selectInput("s_rose_site", "Residual rose for site", CCND, "CM9"),
            note("After removing modelled Hite, Suncor and the asphalt plants, a trial source is placed at every grid node; colour =",
                 " how much it improves the fit (1 = best). Peak: 550 m west of the modelled Hite centre, the plant's",
                 " west edge where Metro's Delgany interceptor enters.")),
          intro("After the model removes the expected contributions of Hite, Suncor and the asphalt plants, some H2S remains unexplained.",
            " The scan places a trial source at each point of a grid and measures how much it improves the fit at all monitors;",
            " brighter points fit better. The best location lies about 550 m west of the modelled Hite centre, at the plant's west",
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
            " sensor readings; and few things besides the wastewater plant and the refinery emit it, so a rise in H2S downwind of a",
            " source can be credited to that source. Carbon monoxide, nitrogen dioxide and the BTEX compounds (benzene, toluene,",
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
  if (is.null(MOB)) nav_panel("Mobile labs",
    card(card_header("CDPHE mobile laboratories: summary"),
      intro("CDPHE's mobile laboratories drove through the area on about 200 days between February 2023 and June 2025,",
        " measuring H2S, BTEX and other gases every second. The second-by-second record is not public, so this version shows",
        " summaries. The first table compares each pass within 300 m of a monitor with the monitor's reading at the same time.",
        " The two do not track each other pass by pass, mainly because concentrations sit close to the instruments' detection",
        " limits. CCND xylenes also read several times higher than the mobile labs, which suggests that the CCND xylene channel",
        " reads high."),
      h5("Mobile vs fixed sites, all passes"), DTOutput("mo_pub_cmp"), h5("By site"), DTOutput("mo_pub_site"),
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
            note("Track inside the study area, coloured by the mobile reading (every 2nd second). Circles are the CCND",
                 " sites, coloured by their published 1-h mean over the drive (same colour scale), where measured.")),
          intro("Pick a day to see the route a mobile lab drove and what it measured. The large circles show what the CCND",
            " monitors recorded over the same hours, on the same colour scale, so you can compare the two directly. Mobile H2S",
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
          layout_columns(col_widths = c(7, 5), plotlyOutput("mo_scatter", height = "500px"), DTOutput("mo_cmp")))))),
  nav_panel("About",
    card(card_body(
      h4("What this is"),
      p("An explorer for the data and results behind the analysis of hydrogen sulfide (H2S) emissions from Metro Water",
        " Recovery's Robert W. Hite Treatment Facility, the Suncor refinery and other H2S emitters in north Denver and",
        " Commerce City. Code: github.com/pdez90/sources_emissionsrates."),
      h4("Data"),
      tags$ul(
        tags$li("CCND community network (CM1-CM10; Onterris/Montrose): published 1-h means of H2S, SO2, NO2, CO, tVOC and",
                " (2025, six sites) BTEX; native 5-min values for 2024-2025 shared by Onterris on request."),
        tags$li("CDPHE MT GOAT Birch Street: Teledyne T101 H2S at 1 s (shown as 1-min), Oct 2025 - Jun 2026."),
        tags$li("CDPHE mobile laboratories: 1 Hz, Feb 2023 - Jun 2025, inside the study area."),
        tags$li("Wind: CCND CM8 vane, speed scaled by 1/0.37 to match Birch (regional transport wind)."),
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
      p("The two Hite points are the centres of the plant's main (52 ha) and north (14 ha) areas as outlined in OpenStreetMap;",
        " the model splits Hite's emissions between them in proportion to area. Hite does not report to EPA's Toxics Release",
        " Inventory, because publicly owned treatment works are outside it. The Suncor point is its TRI facility coordinate,",
        " and the asphalt plants are at their NEI 2020 coordinates."),
      h4("Important caveats"),
      tags$ul(
        tags$li("Six CCND sites switched to Teledyne T101 analyzers in 2025; the others kept the original sensors, which",
                " read about 0.72 x the true plume enhancement at CM4. Install dates are assumed (1 Jan 2025)."),
        tags$li("Only H2S has a reference check. Other CCND species are shown as published."),
        tags$li("2024 H2S is heavily censored (91% of native 5-min values are zero)."),
        tags$li("CM8 read implausibly high H2S on 20 Feb - 3 Mar 2025 (start-up issue); it is excluded from estimates.")),
      if (PRIVATE) h4("Private data"),
      if (PRIVATE) p("This build contains the Onterris native 5-min data and CDPHE 1-Hz mobile data, which are not public.",
        " Do not deploy it publicly without the data owners' agreement.")
      else p(class = "text-muted", "Public build: the Onterris native 5-min data and the CDPHE 1-Hz mobile record are not included."))))
)

# ============================== server ==============================
server <- function(input, output, session) {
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
    lt <- d$t - 1800                                                   # centre of the averaging hour
    d[, `:=`(hour = as.integer(format(lt, "%H", tz = TZ)), wday = factor(format(lt, "%a", tz = TZ), levels = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")),
             month = as.integer(format(lt, "%m", tz = TZ)))][]
  })
  ylab <- reactive(paste(label_of(input$p_sp), unit_of(input$p_sp)))
  line_by <- function(d, x, xt) plot_ly(d, x = as.formula(paste0("~", x)), y = ~value, color = ~site, colors = SITE_COL[unique(d$site)], type = "scatter", mode = "lines+markers") |>
    layout(xaxis = list(title = xt), yaxis = list(title = ylab()))
  output$p_diurnal <- renderPlotly(line_by(pat_data()[, .(value = mean(value)), keyby = .(site, hour)], "hour", "Hour (MST, hour centre)"))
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
  output$e_map <- renderPlotly({
    s <- merge(sel_sites(), SITES, by = "site"); req(nrow(s) > 0)
    ln <- rbindlist(lapply(seq_len(nrow(s)), function(j) { d <- dest(s$lat[j], s$lon[j], s$wfrom[j], 4000)
      data.table(site = s$site[j], lat = c(s$lat[j], d$lat, NA), lon = c(s$lon[j], d$lon, NA)) }))
    silent <- SITES[!site %in% s$site]
    p <- plot_ly() |>
      add_trace(data = ln, type = "scattermapbox", mode = "lines", lat = ~lat, lon = ~lon, line = list(width = 3, color = "#d62728"), name = "Upwind from site", hoverinfo = "none") |>
      add_trace(data = silent, type = "scattermapbox", mode = "markers", lat = ~lat, lon = ~lon, marker = list(size = 10, color = "grey"), name = "Did not see it",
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
    dec <- c(Hite = "Modelled: the study target; the cogeneration plant reports H2S, and process H2S is not inventoried",
             Suncor = "Modelled: reports H2S to both inventories", Trumbull = "Modelled: reports 5.4 t/yr of H2S",
             DenverRoofing = "Modelled: reports 3.9 t/yr of H2S", P66 = "Not modelled: reports no H2S",
             UnitedAsphalts = "Not modelled: reports less than 0.01 t/yr of H2S")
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
      add_trace(x = c(0, mx), y = c(0, mx), type = "scatter", mode = "lines", line = list(color = "grey", dash = "dash"), name = "1:1", inherit = FALSE) |>
      layout(xaxis = list(title = "Fixed site (ppb)"), yaxis = list(title = "Mobile pass mean (ppb)")) })
  output$mo_pub_cmp <- renderDT({ d <- copy(RES$mobile_cmp); req(d); d[, species := full_name(species)]; DT_(sig(d), 10) })
  output$mo_pub_site <- renderDT({ d <- copy(RES$mobile_site); req(d); d[, species := full_name(species)]; DT_(sig(d), 10) })
  output$mo_pub_desc <- renderDT({ d <- copy(RES$desc_mobile); req(d); d[, species := full_name(species)]; DT_(sig(d), 20) })
  output$mo_cmp <- renderDT({ d <- cmp()
    s <- d[, .(passes = .N, mobile_median = median(mob), fixed_median = median(fix), spearman = if (.N > 4) cor(mob, fix, method = "spearman") else NA_real_), by = site]
    s <- rbind(s, d[, .(site = "All", passes = .N, mobile_median = median(mob), fixed_median = median(fix), spearman = cor(mob, fix, method = "spearman"))]); DT_(sig(s), 12) })
}

shinyApp(ui, server)
