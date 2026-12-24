# "Become an air pollution investigator": seven interactive activities. Sourced by app.R after site_pages.R.
# Every activity carries a label: observed measurements, research model estimates, or illustrative simulation.
# The two animations are client-side (www/investigator.js); the other two use aggregate results already in site.rds.

badge <- function(kind) switch(kind,
  observed = span(class = "badge bg-success", "Observed measurements"),
  model = span(class = "badge bg-primary", "Research model estimates"),
  span(class = "badge bg-secondary", "Illustrative simulation"))
rng <- function(id, label, min, max, value, step = 1, lab = NULL) div(class = "mb-2",
  tags$label(`for` = id, class = "form-label small mb-0", label, if (!is.null(lab)) span(id = lab, class = "text-muted ms-1")),
  tags$input(type = "range", class = "form-range", id = id, min = min, max = max, value = value, step = step))
sel <- function(id, label, choices) div(class = "mb-2", tags$label(`for` = id, class = "form-label small mb-0", label),
  tags$select(id = id, class = "form-select form-select-sm", lapply(names(choices), function(n) tags$option(value = choices[[n]], n))))
preset <- function(key, label) tags$button(type = "button", class = "btn btn-outline-primary btn-sm me-1 mb-1", `data-pl-preset` = key, label)

# geography for the plume simulator: facility outlines and monitor positions (all public)
INV_GEO <- local({
  g <- SITE$geo; m <- ld("meta.rds")$sites; if (is.null(g) || is.null(m)) return(NULL)
  ring <- function(d) if (is.null(d)) list() else lapply(seq_len(nrow(d)), function(i) c(d$lon[i], d$lat[i]))
  hb <- g$hite_areas[kind == "plant_boundary"]; hb <- hb[osm_way_id == hb$osm_way_id[1]]
  pp <- g$p66_sources[source == "P66_TANKS_AREA"]
  p66 <- if (nrow(pp)) data.table(lon = c(pp$lon_min, pp$lon_min, pp$lon_max, pp$lon_max), lat = c(pp$lat_min, pp$lat_max, pp$lat_max, pp$lat_min)) else NULL
  ctr <- function(d, r) list(lon = mean(range(d$lon)), lat = mean(range(d$lat)), r = r)
  jsonlite::toJSON(list(box = list(lonmin = -104.975, lonmax = -104.895, latmin = 39.778, latmax = 39.836),
    poly = list(hite = ring(hb), suncor = ring(g$suncor_fence), p66 = ring(p66)),
    centers = list(hite = ctr(hb, 300), suncor = ctr(g$suncor_fence, 350), p66 = ctr(p66, 120)),
    monitors = m[, .(site, lat, lon)]), auto_unbox = TRUE, digits = 6)
})


# "What can satellites see?": results of our own checks of public satellite data over the three facilities (December 2026).
# w and h are nominal pixel sizes in km; the squares on the chart are drawn to scale but their placement is only an example.
SAT <- data.table(
  id = c("s2", "ls", "viirs", "tempo_no2", "trop_so2", "oco", "emit_co2", "tan_co2", "emit_ch4", "tan_ch4", "s2_ch4"),
  name = c("Sentinel-2: flares (heat)", "Landsat 8 and 9: flares (heat)", "VIIRS: flares at night (heat)", "TEMPO: nitrogen dioxide", "TROPOMI: sulfur dioxide",
    "OCO-2 and OCO-3: carbon dioxide", "EMIT: carbon dioxide", "Tanager-1: carbon dioxide", "EMIT: methane", "Tanager-1: methane", "Sentinel-2: methane"),
  w = c(0.02, 0.03, 0.375, 2.4, 3.5, 2, 0.06, 0.03, 0.06, 0.03, 0.02), h = c(0.02, 0.03, 0.375, 4.8, 5.5, 2, 0.06, 0.03, 0.06, 0.03, 0.02),
  pixel = c("20 meters", "30 meters", "375 meters", "about 11.5 square kilometers", "3.5 by 5.5 kilometers", "about 2 kilometers", "60 meters", "30 meters", "60 meters", "30 meters", "20 meters"),
  when = c("About 11 am, every few days", "About 11 am, about every 8 days", "About 1:30 am and pm, several passes a night", "Every daylight hour", "About 1:30 pm, daily",
    "Irregular", "Irregular (on the Space Station)", "Only when pointed at a target", "Irregular (on the Space Station)", "Only when pointed at a target", "About 11 am, every few days"),
  used = c("701 clear scenes, November 2017 to December 2026", "Clear scenes over the same years", "6,357 clear night passes, 2018 to December 2026",
    "About 6,000 clear scans on 937 days, August 2023 to December 2026", "1,128 overpasses, April 2018 to November 2026", "The 38 best of 110 overpasses within 30 km",
    "15 usable scenes", "1 usable scene (25 March 2026)", "11 scenes over the wastewater plant and 10 over the refinery, April 2023 to April 2026", "1 scene (25 March 2026)", "518 overpasses over the wastewater plant"),
  verdict = c("Seen", "Seen", "Not reliable", "Seen, but cannot say whose", "Not seen", "Not seen", "Not seen", "Not seen", "Not seen", "Not seen", "Not useful"),
  result = c("At least one of three refinery flares was lit in about half of clear scenes (49%; 22 to 61% depending on how strict the test is).",
    "Flares were lit in 73% of clear scenes, using a different test from Sentinel-2.",
    "A heat source appeared on 9% of passes, but with a seasonal pattern shared by unrelated places 16 to 26 km away, so we do not trust it.",
    "The area around the refinery and the Cherokee power station is a nitrogen dioxide hotspot, near the top 1% of urban Denver. The peak sits about 3.7 km west, near Interstate 25.",
    "No sulfur dioxide signal. The satellite could only have seen releases of about 6,000 to 15,000 tons a year, roughly 30 times what the refinery reports (about 208 tons).",
    "The refinery alone was not detected. The refinery and the power station together gave only a weak hint.",
    "The refinery was not detected. As a check, the Cherokee power station, whose output is known, was detected in only 3 of 13 scenes.",
    "Neither the refinery nor the power station was detected in the one usable scene.",
    "No convincing methane plume at the wastewater plant or the refinery. One odd scene was degraded by cloud and is probably not real.",
    "No methane plume at the wastewater plant or the refinery. The same scene did find two landfill plumes elsewhere.",
    "Far too insensitive: a release of about 30 metric tons an hour would be needed for an even chance of detection."),
  limit = c("Tells us a flare is lit or not. It cannot tell how much gas is burned, how much sulfur it holds, or how well it burns. A separate hot spot near Phillips 66 is very likely that terminal's own vapor combustor, not the refinery.",
    "As for Sentinel-2: on or off only.",
    "One pixel covers the refinery, the wastewater plant and the fuel terminal together, so it cannot separate them.",
    "One pixel is larger than the refinery, and the hotspot spreads over the refinery, the power station and busy highways. The pattern drops on weekends much as traffic does. This hotspot must not be attributed to the refinery.",
    "Not seeing it says nothing about whether the reported figure is right: the report is far below what the satellite can detect.",
    "The pixels cannot separate the refinery from the power station 1.8 km away.",
    "A sensor that misses a known power station most of the time cannot give a trustworthy upper limit for the refinery.",
    "At the refinery's expected output the chance of detection was under half (about 43%).",
    "In the best case the sensor needed about 1.4 to 1.5 metric tons of methane an hour to see a plume. That is a best case, not a firm limit.",
    "In the best case the sensor needed about 0.64 metric tons of methane an hour. That is a best case, not a firm limit.",
    "Sharp pixels do not help if the sensor is not sensitive to the gas."))
SAT_CH <- setNames(SAT$id, SAT$name)

MX_SITES <- c("CM8 (nearest Hite)" = "CM8", "CM2" = "CM2", "CM10" = "CM10", "CM7" = "CM7", "CM1" = "CM1")

investigate_ui <- page(
  h2("Become an air pollution investigator"),
  lead("Explore how pollution moves through north Denver, discover what different monitoring systems can detect, and investigate",
    " which changes could improve the air in a neighborhood."),
  intro("Each activity is labeled. ", badge("observed"), " uses our monitoring data. ", badge("model"), " uses results from our research model. ",
    badge("sim"), " uses simplified physics to show an idea, and is not a forecast."),
  navset_card_tab(id = "inv_tabs",
    # ------------------------------------------------------------ 1. follow the pollution
    nav_panel("1. Follow the pollution",
      p(badge("sim"), " Change the weather and watch pollution travel. The colored dots are pollution from each facility; a monitor's orange halo grows with what it reads."),
      div(preset("windy", "A windy afternoon"), preset("still", "A still summer night"), preset("two", "Two facilities upwind"),
        preset("stack", "An elevated stack release"), preset("tank", "A leaking storage tank")),
      p(id = "pl_note", class = "small text-muted", "Pick a scenario, or set your own conditions on the right. Click the map to add a monitor; click a monitor to select it."),
      layout_columns(col_widths = c(8, 4),
        div(tags$canvas(id = "pl_canvas", width = 900, height = 640, style = "width: 100%; border: 1px solid #ccc; border-radius: 4px; cursor: crosshair;")),
        div(
          sel("pl_poll", "Pollutant (sets which facilities emit)", c("Hydrogen sulfide" = "h2s", "Benzene" = "benzene", "Methane" = "methane")),
          rng("pl_dir", "Wind direction", 0, 359, 225, 5, "pl_dir_l"), rng("pl_speed", "Wind speed", 0.2, 8, 3, 0.1, "pl_speed_l"),
          sel("pl_time", "Atmosphere", c("Daytime (well mixed)" = "day", "Night (shallow, stable layer)" = "night")),
          sel("pl_height", "Suncor release height", c("Near the ground (tanks, leaks)" = "ground", "Tall stack or flare" = "stack")),
          rng("pl_r_hite", "Hite emission rate", 0, 200, 100, 10, "pl_r_hite_l"), rng("pl_r_suncor", "Suncor emission rate", 0, 200, 100, 10, "pl_r_suncor_l"),
          rng("pl_r_p66", "Phillips 66 emission rate", 0, 200, 100, 10, "pl_r_p66_l"),
          tags$b(class = "small", "What the monitors read (highest first)"), div(id = "pl_bars", class = "mt-1"),
          div(class = "small", span(style = "color:#b2182b", "\u25a0 Hite "), span(style = "color:#2166ac", "\u25a0 Suncor "), span(style = "color:#1a9850", "\u25a0 Phillips 66")),
          div(id = "pl_readout", class = "alert alert-light small mt-2 mb-0"))),
      div(id = "pl_take", class = "alert alert-warning py-2 mt-2", style = "max-width: 1000px;"),
      quote_box(tags$b("The same facility can release the same amount of pollution on two different days and produce very different concentrations in a neighborhood.")),
      note("This is an educational simulation. It moves particles with a steady wind plus random spreading, and treats still air very roughly.",
        " The emission rates are relative, not our estimates, and the readings have no units. Our research uses different models, described under ",
        goto("How the model works", "Model"), ".")),
    # ------------------------------------------------------------ 2. why nights are worse
    nav_panel("2. Why pollution can build up at night",
      p(badge("sim"), " Move through a day while the facility keeps emitting at the same rate. Watch how much air is available to dilute the pollution."),
      tags$canvas(id = "dn_canvas", width = 1000, height = 380, style = "width: 100%; border: 1px solid #ccc; border-radius: 4px;"),
      layout_columns(col_widths = c(5, 7),
        div(rng("dn_hour", "Time of day:", 0, 23.75, 15, 0.25, "dn_time"),
          tags$button(id = "dn_play", type = "button", class = "btn btn-primary btn-sm me-1", "Play a full day"),
          tags$button(id = "dn_reset", type = "button", class = "btn btn-outline-secondary btn-sm", "Reset emissions and mixing"),
          div(class = "mt-3", rng("dn_emis", "Now change emissions yourself (% of the usual rate)", 25, 200, 100, 5)),
          div(class = "form-check", tags$input(type = "checkbox", class = "form-check-input", id = "dn_manual"),
            tags$label(class = "form-check-label small", `for` = "dn_manual", "Set the mixing depth by hand")),
          rng("dn_mix", "Mixing depth (meters)", 50, 1500, 1500, 10)),
        div(
          lapply(list(c("How much pollution the facility releases", "dn_q_emis", "dn_b_emis", "#8c510a"),
            c("How much air is available to dilute it", "dn_q_air", "dn_b_air", "#4393c3"),
            c("How much reaches the neighborhood monitor", "dn_q_conc", "dn_b_conc", "#d6604d")), function(x)
            div(class = "mb-3", div(class = "small", tags$b(x[1]), ": ", span(id = x[2])),
              div(style = "height: 16px; background: #eee;", div(id = x[3], style = sprintf("height: 16px; width: 10%%; background: %s;", x[4]))))))),
      div(id = "dn_take", class = "alert alert-warning py-2 mt-2", style = "max-width: 1000px;"),
      quote_box(tags$b("A nighttime increase in pollution does not necessarily mean a facility has increased its emissions.")),
      note("The mixing depths here are schematic (about 100 m at night and 1,500 m in mid-afternoon) and the wind is held constant. Real nights vary, and still air",
        " adds to the effect. See what the monitors recorded on the ", goto("hydrogen sulfide page", "H2S"), ".")),
    # ------------------------------------------------------------ 3. find the source
    nav_panel("3. Find the source",
      p(badge("sim"), " A monitor has recorded elevated hydrogen sulfide. Which source is responsible? Choose, then reveal more evidence and see whether you change your mind."),
      layout_sidebar(sidebar = sidebar(width = 320,
          selectInput("fs_scn", "Case", c("Case 1: an evening reading" = "a", "Case 2: a late-afternoon reading" = "b", "Case 3: a 2 am reading" = "c")),
          radioButtons("fs_guess", "Your answer so far", c("Hite", "Suncor", "Phillips 66", "A nearby sewer", "Multiple sources", "Insufficient information"), selected = character(0)),
          actionButton("fs_next", "Reveal the next piece of evidence", class = "btn-primary btn-sm mb-1"),
          actionButton("fs_show", "Show the answer", class = "btn-outline-primary btn-sm mb-1"),
          actionButton("fs_reset", "Start this case again", class = "btn-outline-secondary btn-sm")),
        uiOutput("fs_evidence"), uiOutput("fs_plausible"), uiOutput("fs_answer")),
      quote_box(tags$b("Sometimes the honest answer is that the available measurements cannot identify the source.")),
      note("These three cases are invented for teaching. They follow patterns in our data: from the monitor nearest Hite, the wastewater plant lies to the south-west and the refinery to the south,",
        " about 45 degrees apart; methane tends to travel with wastewater emissions and benzene with petroleum; routine mobile surveys ran between 7 am and 5 pm.",
        " Our research does this with a network of monitors and a model, described under ", goto("Sources and emissions", "Sources"), ".")),
    # ------------------------------------------------------------ 4. discover what we miss
    nav_panel("4. Discover what we miss",
      p(badge("observed"), " Plan a monitoring campaign and see what it would have caught. This uses the hourly hydrogen sulfide record from the community monitors in 2025."),
      layout_sidebar(sidebar = sidebar(width = 320,
          div(actionButton("mx_p_day", "Typical daytime monitoring", class = "btn-outline-primary btn-sm mb-1"),
            actionButton("mx_p_eve", "Evening monitoring", class = "btn-outline-primary btn-sm mb-1"),
            actionButton("mx_p_all", "Continuous monitoring", class = "btn-outline-primary btn-sm mb-1")),
          selectInput("mx_site", "Monitoring location", MX_SITES),
          sliderInput("mx_hours", "Hours monitored each day (start to end)", 0, 24, c(7, 17), step = 1),
          selectInput("mx_days", "Days of the week", c("Weekdays only" = "wk", "Every day" = "all", "Weekends only" = "we")),
          selectInput("mx_season", "Season", c("All of 2025" = "all", "Spring (March to May)" = "spring", "Summer (June to August)" = "summer",
            "Fall (September to November)" = "fall", "Winter (December to February)" = "winter")),
          selectInput("mx_n", "Number of monitoring days", c("Every eligible day" = "0", "5 days" = "5", "10 days" = "10", "20 days" = "20", "50 days" = "50")),
          actionButton("mx_draw", "Draw different days", class = "btn-outline-secondary btn-sm")),
        uiOutput("mx_stats"),
        plotlyOutput("mx_plot", height = "380px"),
        uiOutput("mx_take"),
        takeaway("the shaded hours are your campaign. Compare the bars inside the shading with those outside it.",
          "at the monitor nearest Hite, daytime campaigns sample the cleanest hours of the day and miss most elevated episodes.",
          "a campaign of a few days depends heavily on which days are drawn. Press \"Draw different days\" to see how much the answer changes.")),
      quote_box(tags$b("When we measure pollution can be just as important as where we measure it.")),
      note("An episode is a run of consecutive hours above 10 parts per billion. \"Encountered\" means at least one of its hours fell inside the campaign;",
        " \"began during monitoring\" means its first hour did. Peak hours are the highest 1% of hours in the chosen season.")),
    # ------------------------------------------------------------ 5. explore solutions
    nav_panel("5. Explore solutions",
      p(badge("model"), " Reduce emissions and see how average hydrogen sulfide at each monitor would change, according to our research model for 2025."),
      div(class = "alert alert-info", style = "max-width: 1100px;", tags$b("How to read this. "),
        "These scenarios show how much air quality could improve based on the pollution our model can currently attribute to each source. Some measured pollution remains unexplained.",
        " Industrial facilities may contribute to this unexplained portion, particularly during calm conditions when identifying individual sources is difficult."),
      layout_sidebar(sidebar = sidebar(width = 320,
          div(actionButton("rd_p_hite", "Hite reduces by 50%", class = "btn-outline-primary btn-sm mb-1"),
            actionButton("rd_p_ref", "Refinery area reduces by 50%", class = "btn-outline-primary btn-sm mb-1"),
            actionButton("rd_p_both", "Both reduce by 50%", class = "btn-outline-primary btn-sm mb-1"),
            actionButton("rd_p_zero", "Start over", class = "btn-outline-secondary btn-sm mb-1")),
          sliderInput("rd_hite", "Hite wastewater treatment: reduction", 0, 100, 0, step = 5, post = "%"),
          sliderInput("rd_ref", "Suncor and Phillips 66 area, near-ground: reduction (uncertain, see note)", 0, 100, 0, step = 5, post = "%"),
          div(class = "alert alert-warning small py-2", tags$b("The refinery figure is uncertain. "), "We cannot yet reliably say how much hydrogen sulfide the refinery releases. Our model produced similar estimates at locations where no major hydrogen sulfide source is known to exist. The refinery slider is kept so you can explore it, but the size of any improvement from reducing refinery emissions remains uncertain. It does not mean that the refinery releases no hydrogen sulfide."),
          sliderInput("rd_asph", "Other identified source (asphalt plants): reduction", 0, 100, 0, step = 5, post = "%")),
        plotlyOutput("rd_plot", height = "420px"),
        uiOutput("rd_text"),
        tableOutput("rd_tab"),
        card(card_header(tags$b("Why does a 50% cut in emissions give a much smaller change at some monitors?")), card_body(
          p("Because the model can only reduce the part of the pollution it has traced to a source. At most monitors that part is small, so halving it changes the total only slightly.",
            " A small change here does not mean that cutting industrial emissions would achieve little. It means our current estimates explain only part of what the monitors measure."),
          p(tags$b("What the gray, unassigned part could include:")),
          tags$ul(tags$li(tags$b("Still-air hours. "), "Most of the highest readings come when winds are too weak to trace pollution to a source. The model leaves all of that unassigned, even though nearby facilities are the likeliest contributors."),
            tags$li(tags$b("Background. "), "Hydrogen sulfide present across the region, and the lowest levels the instruments can register."),
            tags$li(tags$b("Sources we did not model. "), "Sewers, other industrial sites and anything not included as a source."),
            tags$li(tags$b("Releases the monitors under-sample. "), "Emissions from tall stacks and flares, and short events."),
            tags$li(tags$b("Model uncertainty. "), "The model is a simplification, and the refinery-area estimate in particular is less certain."))))),
      quote_box(tags$b("Reducing emissions at one source may produce substantial improvements in some neighborhoods and relatively modest improvements in others.")),
      note("The improvements shown are a lower bound, not a prediction. We keep the gray part visible and do not divide it among the facilities.",
        " Suncor and Phillips 66 are grouped because the measurements cannot separate them, and the refinery-area estimate is less certain than Hite's and covers near-ground releases only.",
        " Only hydrogen sulfide is shown, because it is the only pollutant with monitor-by-monitor model results.",
        " The tool assumes concentrations fall in proportion to emissions. CM3, CM4 and CM5 used the original low-cost sensors, which read less reliably.")),
    # ------------------------------------------------------------ 6. test a mobile survey
    nav_panel("6. Test a mobile survey",
      p(badge("sim"), " A survey vehicle drives across the plume from a facility whose emission rate we know: 20 tons a year. Try four ways of turning its readings into an emission rate."),
      div(tags$button(id = "mb_one", type = "button", class = "btn btn-primary btn-sm me-1", "Drive across once"),
        tags$button(id = "mb_many", type = "button", class = "btn btn-outline-primary btn-sm me-1", "Drive across 30 times"),
        tags$button(id = "mb_reset", type = "button", class = "btn btn-outline-secondary btn-sm", "Start over")),
      layout_columns(col_widths = c(7, 5),
        div(class = "mt-2", tags$canvas(id = "mb_canvas", width = 900, height = 300, style = "width: 100%; border: 1px solid #ccc; border-radius: 4px;"),
          tags$canvas(id = "mb_trace", width = 900, height = 170, style = "width: 100%; margin-top: 6px;"),
          rng("mb_thr", "Detection threshold:", 0.5, 4, 1.5, 0.1, "mb_thr_l")),
        div(class = "mt-2", div(id = "mb_table"), div(id = "mb_take", class = "alert alert-warning py-2 mt-2", style = "max-width: 1000px;"))),
      tech("Reveal: what our research found for the real surveys",
        p(badge("model"), " We repeated the peak-based method on simulated surveys along the vehicles' actual routes, with a known emission rate."),
        stat_table(c("Simulated source", "Overestimation with the peak-based method studied"), list(
          c("Hite, hydrogen sulfide", "about 27 times (range 14 to 63)"),   # steps 55 and 85, full van record; not the 28 of step 82 (four encounter days)
          c("Suncor, hydrogen sulfide", sprintf("about %s times (range 30 to 157)", f0(kv("suncor_peak", "h2s_peak_inflation")))),
          c("Suncor, benzene", sprintf("about %s times (range 86 to 291)", f0(kv("suncor_peak", "bz_peak_inflation")))))),
        p(class = "small text-muted", "These factors apply to the particular simulated conditions and to the peak-based procedure studied. They are not a general correction factor.",
          " The same effect appears at both facilities, so it is a property of the method and not of either plant.")),
      quote_box(tags$b("Measuring the most polluted part of a plume and using it to estimate typical emissions can substantially exaggerate how much a facility releases.")),
      note("Why the methods differ. At any moment a plume is a narrow, wandering ribbon, several times more concentrated than its long-term average, and on some days it is far more diluted than on others.",
        " The highest reading catches the ribbon at its strongest on the least diluted day. Dropping the drives with no clear plume keeps only the strong days.",
        " Averaging across the whole road on every drive, including the drives that found little, recovers the true rate. The numbers here are illustrative; the size of the effect in our research is described on the ",
        goto("hydrogen sulfide page", "H2S"), " under mobile peaks.")),

    nav_panel("7. What can satellites see?",
      p(badge("observed"), " Satellites pass over north Denver every day. Choose one and see how much ground a single measurement covers, and what we found when we checked its public data over these facilities."),
      layout_columns(col_widths = c(4, 8),
        div(selectInput("sat_inst", "Choose a satellite and what it looks for", SAT_CH, selected = "tempo_no2"),
          uiOutput("sat_card")),
        div(plotlyOutput("sat_plot", height = "440px"),
          p(class = "small text-muted", "The orange square is one measurement (one pixel), drawn to scale and centered on the refinery as an example. Real pixels fall in a different place on every pass."))),
      uiOutput("sat_take"),
      p(goto("What satellite images of flaring showed at Suncor, and why satellites alone cannot size a flare", "Suncor")),
      card(card_header(tags$b("Everything we checked")), card_body(
        stat_table(c("Satellite", "Looks for", "One pixel covers", "What we found"), lapply(seq_len(nrow(SAT)), function(i)
          c(sub(":.*", "", SAT$name[i]), sub(".*: ", "", SAT$name[i]), SAT$pixel[i], SAT$verdict[i]))),
        p(class = "small mb-0", "Not checked yet: VIIRS Nightfire (license applied for) and GHGSat (a commercial satellite with no public scenes of Denver that we could find).",
          " The Carbon Mapper catalog of 13 public methane scenes over the refinery lists no plume at any of the three facilities; one scene needed 355 to 2,135 kilograms an hour for a 90% chance of detection."))),
      quote_box(tags$b("No satellite measures hydrogen sulfide or benzene, the two pollutants residents here are most exposed to. And when a satellite does not see something, that does not show the facility's reported emissions are right or wrong.")),
      note("Satellites complement monitors on the ground; they do not replace them. Most pass at about the same time each day, usually around midday, while hydrogen sulfide here is highest at night.",
        " Data sources: NASA (TEMPO, EMIT, OCO-2 and OCO-3, VIIRS), the European Space Agency and Copernicus (Sentinel-2, TROPOMI), the U.S. Geological Survey (Landsat) and Carbon Mapper (Tanager-1 and its plume catalog)."))),
  if (!is.null(INV_GEO)) tags$script(HTML(sprintf("window.INV_GEO = %s;", INV_GEO))),
  tags$script(src = "investigator.js"),
  p(class = "mt-3", goto("Hydrogen sulfide: why is it highest at night?", "H2S"), " \u00b7 ", goto("What are monitoring systems missing?", "Questions"), " \u00b7 ",
    goto("What should change?", "Change")),
  WORKING)

investigate_server <- function(input, output, session) {
  # ---------- 3. what does a monitoring campaign catch? ----------
  mx_all <- reactive({ h <- SITE$h2s_hourly; req(h, input$mx_site)
    d <- h[site == input$mx_site & instrument == "T101" & !is.na(v) & format(t, "%Y") == "2025"]; setorder(d, t)
    d[, `:=`(hr = as.integer(format(t, "%H")), day = as.Date(format(t, "%Y-%m-%d")), mon = as.integer(format(t, "%m")))]
    d[, wd := as.integer(format(day, "%u"))]
    ms <- switch(input$mx_season, spring = 3:5, summer = 6:8, fall = 9:11, winter = c(12, 1, 2), 1:12); d <- d[mon %in% ms]; req(nrow(d) > 48)
    d[, hi := v > 10]; d[, gap := c(Inf, diff(as.numeric(t)) / 3600)]; d[, ep := cumsum(hi & (!shift(hi, fill = FALSE) | gap > 1))]; d[hi == FALSE, ep := NA_integer_]
    d[, top := v >= quantile(v, 0.99)]; d })
  mx_days_pick <- reactive({ d <- mx_all(); input$mx_draw
    ok <- unique(d[switch(input$mx_days, wk = wd <= 5, we = wd >= 6, rep(TRUE, .N))]$day); n <- as.integer(input$mx_n)
    if (n > 0 && length(ok) > n) sort(sample(ok, n)) else ok })
  mx_camp <- reactive({ d <- copy(mx_all()); hrs <- input$mx_hours
    d[, inc := day %in% mx_days_pick() & hr >= hrs[1] & hr < hrs[2]]; d })
  output$mx_stats <- renderUI({ d <- mx_camp(); pc <- function(x) if (is.na(x)) "n/a" else sprintf("%.0f%%", 100 * x)
    if (!any(d$inc)) return(div(class = "alert alert-warning", "This campaign has no monitored hours. Widen the hours or the days."))
    e <- d[!is.na(ep), .(enc = any(inc), began = inc[1]), by = ep]; ne <- nrow(e)
    m_in <- mean(d[inc == TRUE]$v); m_all <- mean(d$v)
    tagList(layout_column_wrap(width = 1/4,
      fact(if (ne) pc(mean(e$enc)) else "none", "Elevated episodes encountered",
        if (ne) sprintf("%d of %d episodes above 10 ppb. %d began during monitoring; %d were missed entirely.", sum(e$enc), ne, sum(e$began), sum(!e$enc)) else "No episodes above 10 ppb in this period."),
      fact(pc(1 - mean(d[top == TRUE]$inc)), "Peak hours missed", sprintf("%d of the %d highest hours fell outside the campaign.", sum(!d[top == TRUE]$inc), sum(d$top))),
      fact(sprintf("%.1f ppb", m_in), "Average while monitoring", sprintf("Across %s monitored hours on %d days.", format(sum(d$inc), big.mark = ","), uniqueN(d[inc == TRUE]$day))),
      fact(sprintf("%.1f ppb", m_all), "Average across all hours", sprintf("The campaign reads %s the full record (%+.1f ppb).",
        if (m_in < m_all) sprintf("%.0f%% below", 100 * (1 - m_in / m_all)) else sprintf("%.0f%% above", 100 * (m_in / m_all - 1)), m_in - m_all)))) })
  output$mx_plot <- renderPlotly({ d <- mx_camp(); hrs <- input$mx_hours
    a <- d[, .(mean = mean(v), p95 = quantile(v, 0.95), starts = sum(!is.na(ep) & !duplicated(ep))), by = hr][order(hr)]
    lab <- function(h) sprintf("%d %s", ifelse(h %% 12 == 0, 12, h %% 12), ifelse(h < 12, "am", "pm"))
    plot_ly(a, x = ~hr) |>
      add_bars(y = ~mean, name = "Average", marker = list(color = ifelse(a$hr >= hrs[1] & a$hr < hrs[2], "#2c7fb8", "#bdbdbd")),
        hovertext = ~sprintf("%s: average %.1f ppb; %d episodes began in this hour", lab(hr), mean, starts), hoverinfo = "text") |>
      add_lines(y = ~p95, name = "95th percentile (only 1 hour in 20 is higher)", line = list(color = "#d6604d"), hovertext = ~sprintf("%s: 95th percentile %.1f ppb", lab(hr), p95), hoverinfo = "text") |>
      layout(shapes = list(list(type = "rect", x0 = hrs[1] - 0.5, x1 = hrs[2] - 0.5, y0 = 0, y1 = 1, yref = "paper", fillcolor = "#2c7fb8", opacity = 0.12, line = list(width = 0))),
        xaxis = list(title = "Hour of day (local standard time)", tickvals = seq(0, 21, 3), ticktext = lab(seq(0, 21, 3))),
        yaxis = list(title = "Hydrogen sulfide (parts per billion)"), legend = list(orientation = "h", y = 1.12), margin = list(t = 30)) |> config(displayModeBar = FALSE) })
  output$mx_take <- renderUI({ d <- mx_camp(); if (!any(d$inc)) return(NULL); hrs <- input$mx_hours
    e <- d[!is.na(ep), .(enc = any(inc)), by = ep]; ne <- nrow(e); m_in <- mean(d[inc == TRUE]$v); m_all <- mean(d$v); nd <- uniqueN(d[inc == TRUE]$day)
    lab <- function(h) if (h == 24 || h == 0) "midnight" else if (h == 12) "noon" else sprintf("%d %s", ifelse(h %% 12 == 0, 12, h %% 12), ifelse(h < 12, "am", "pm"))
    msg <- if (!ne) "There were no episodes above 10 parts per billion at this monitor in this period, so any schedule looks the same. Try the monitor nearest Hite."
      else if (mean(e$enc) > 0.999) sprintf("This campaign caught every one of the %d episodes. Only monitoring that covers the nights sees the full picture.", ne)
      else sprintf("Monitoring from %s to %s on %d days would have caught %d of %d elevated episodes and reported an average %s the true one. %s",
        lab(hrs[1]), lab(hrs[2]), nd, sum(e$enc), ne, if (m_in < m_all) sprintf("%.0f%% below", 100 * (1 - m_in / m_all)) else sprintf("%.0f%% above", 100 * (m_in / m_all - 1)),
        if (mean(e$enc) < 0.25) "Someone reading only this campaign's report would conclude the air was much cleaner than it was." else if (mean(e$enc) < 0.75) "A sizable share of episodes still fell outside the campaign." else "This schedule covers most of the hours when episodes happen.")
    div(class = "alert alert-warning py-2 mt-2", tags$b("What your choices show: "), msg) })
  observeEvent(input$mx_p_day, { updateSliderInput(session, "mx_hours", value = c(7, 17)); updateSelectInput(session, "mx_days", selected = "wk") })
  observeEvent(input$mx_p_eve, { updateSliderInput(session, "mx_hours", value = c(17, 24)); updateSelectInput(session, "mx_days", selected = "all") })
  observeEvent(input$mx_p_all, { updateSliderInput(session, "mx_hours", value = c(0, 24)); updateSelectInput(session, "mx_days", selected = "all"); updateSelectInput(session, "mx_n", selected = "0") })

  # ---------- 3. find the source (invented teaching cases) ----------
  ALLS <- c("Hite", "Suncor", "Phillips 66", "A nearby sewer", "Multiple sources")
  FS <- list(
    a = list(answer = "Hite", ev = list(
        list("One monitor", "The monitor nearest Hite reads 38 parts per billion of hydrogen sulfide at 9 pm.", ALLS),
        list("Wind", "The wind is steady from the south-west at 3 meters per second. From this monitor, Hite lies to the south-west and the refinery to the south.", c("Hite", "A nearby sewer", "Multiple sources")),
        list("Neighboring monitors", "A monitor farther along the same line reads 12 parts per billion a few minutes later. A monitor south of Hite, upwind, reads almost nothing.", c("Hite", "Multiple sources")),
        list("Other pollutants", "Methane rises together with the hydrogen sulfide. Benzene does not change.", "Hite"),
        list("Mobile laboratory", "A survey vehicle on the road between the plant and the monitor crosses a narrow hydrogen sulfide peak directly downwind of the treatment basins.", "Hite")),
      why = "A steady wind, a second monitor on the same line, a clean upwind monitor and a wastewater chemical signature all point the same way. This is the easy kind of case, and it is rare at night."),
    b = list(answer = "Multiple sources", ev = list(
        list("One monitor", "The monitor nearest Hite reads 22 parts per billion of hydrogen sulfide at 6 pm.", ALLS),
        list("Wind", "The wind is light, about 1.5 meters per second, and swings between south and south-west. That arc covers both Hite and the refinery.", c("Hite", "Suncor", "Phillips 66", "Multiple sources")),
        list("Neighboring monitors", "A monitor to the north-east also reads high. Monitors to the west and far east read background.", c("Hite", "Suncor", "Phillips 66", "Multiple sources")),
        list("Other pollutants", "Methane and benzene both rise with the hydrogen sulfide.", c("Multiple sources")),
        list("Mobile laboratory", "A survey vehicle finds two separate peaks: one downwind of the treatment basins and one along the refinery's boundary.", "Multiple sources")),
      why = "The wind covered two facilities, and the chemistry carried both a wastewater signature (methane) and a petroleum signature (benzene). One monitor read a mixture. How much came from each cannot be read from the concentration alone."),
    c = list(answer = "Insufficient information", ev = list(
        list("One monitor", "The monitor nearest Hite reads 61 parts per billion of hydrogen sulfide at 2 am, the highest reading of the month.", ALLS),
        list("Wind", "The air is almost still: 0.3 meters per second, with the direction changing from minute to minute.", ALLS),
        list("Neighboring monitors", "Several monitors in different directions read high at the same time, with no clear pattern.", ALLS),
        list("Other pollutants", "Methane and benzene are both slightly raised, as they often are in still night air when everything accumulates.", ALLS),
        list("Mobile laboratory", "No survey vehicle was operating. Routine surveys ran between 7 am and 5 pm.", ALLS)),
      why = "This is the highest reading of the three cases and the one we can say least about. In still air there is no direction to follow, every pollutant builds up together, and nobody was measuring nearby. About four in five of the highest readings in our data came in conditions like these."))
  fs_round <- reactiveVal(1); fs_done <- reactiveVal(FALSE); fs_hist <- reactiveVal(character(0))
  fs_restart <- function() { fs_round(1); fs_done(FALSE); fs_hist(character(0)); updateRadioButtons(session, "fs_guess", selected = character(0)) }
  observeEvent(input$fs_scn, fs_restart()); observeEvent(input$fs_reset, fs_restart())
  fs_log <- function() { g <- input$fs_guess; h <- fs_hist(); h[fs_round()] <- if (is.null(g)) "no answer" else g; fs_hist(h) }
  observeEvent(input$fs_next, { if (fs_done()) return(); fs_log(); if (fs_round() < 5) fs_round(fs_round() + 1) else fs_done(TRUE) })
  observeEvent(input$fs_show, { if (!fs_done()) { fs_log(); fs_round(5); fs_done(TRUE) } })
  output$fs_evidence <- renderUI({ sc <- FS[[input$fs_scn]]; req(sc)
    tagList(lapply(seq_len(fs_round()), function(i) div(class = "card mb-2", div(class = "card-body py-2",
      tags$b(sprintf("Round %d. %s: ", i, sc$ev[[i]][[1]])), sc$ev[[i]][[2]])))) })
  output$fs_plausible <- renderUI({ sc <- FS[[input$fs_scn]]; req(sc); ok <- sc$ev[[fs_round()]][[3]]
    div(class = "mb-2", tags$b("Still plausible after this evidence: "), lapply(ALLS, function(a)
      span(class = paste("badge me-1", if (a %in% ok) "bg-warning text-dark" else "bg-light text-muted"), style = if (a %in% ok) NULL else "text-decoration: line-through;", a)),
      if (fs_round() < 5) div(class = "small text-muted mt-1", sprintf("Evidence revealed: %d of 5. Choose an answer on the left, then reveal the next piece.", fs_round())),
      div(class = "alert alert-warning py-2 mt-2", tags$b("What the evidence shows so far: "), if (length(ok) == length(ALLS)) "Nothing has been ruled out. A high reading alone says nothing about where it came from."
        else if (length(ok) == 1) sprintf("Only one explanation is left: %s.", ok) else sprintf("%d of %d explanations are still possible. Each new kind of evidence narrows the list.", length(ok), length(ALLS)))) })
  output$fs_answer <- renderUI({ req(fs_done()); sc <- FS[[input$fs_scn]]; h <- fs_hist(); last <- if (length(h)) h[length(h)] else "no answer"
    div(class = "alert alert-info", p(tags$b(paste0("Answer: ", sc$answer, ". ")), if (identical(last, sc$answer)) "You had it." else sprintf("Your last answer was: %s.", last)), p(sc$why),
      if (length(h) > 1) p(class = "small mb-0", "Your answers by round: ", paste0(paste(sprintf("%d) %s", seq_along(h), ifelse(is.na(h), "no answer", h)), collapse = "; "), "."))) })

  # ---------- 4. what if emissions fell? ----------
  rd_dat <- reactive({ b <- SITE$burden_attr; req(b); b <- b[!site %in% c("CM6", "CM9")]
    k <- c(1 - input$rd_hite / 100, 1 - input$rd_ref / 100, 1 - input$rd_asph / 100)
    b[, .(site = ifelse(site == "BIRCH", "Birch", site), obs = observed_mean_ppb, hite = hite_mod_mean_ppb * k[1], ref = suncor_mod_mean_ppb * k[2], asph = asphalt_mod_mean_ppb * k[3],
      rest = observed_mean_ppb - hite_mod_mean_ppb - suncor_mod_mean_ppb - asphalt_mod_mean_ppb)][, after := hite + ref + asph + rest][order(-obs)] })
  output$rd_plot <- renderPlotly({ d <- rd_dat(); d[, site := factor(site, levels = rev(site))]
    plot_ly(d, y = ~site, orientation = "h", hoverinfo = "text") |>
      add_bars(x = ~hite, name = "Hite", marker = list(color = "#b2182b"), hovertext = ~sprintf("%s: Hite %.2f ppb", site, hite)) |>
      add_bars(x = ~ref, name = "Suncor and Phillips 66 area", marker = list(color = "#2166ac"), hovertext = ~sprintf("%s: refinery and terminal area %.2f ppb", site, ref)) |>
      add_bars(x = ~asph, name = "Asphalt plants", marker = list(color = "#7b3294"), hovertext = ~sprintf("%s: asphalt plants %.2f ppb", site, asph)) |>
      add_bars(x = ~rest, name = "Background and unexplained", marker = list(color = "#bdbdbd"), hovertext = ~sprintf("%s: background and unexplained %.2f ppb", site, rest)) |>
      add_markers(x = ~obs, name = "Measured average today", marker = list(color = "#111", symbol = "line-ns-open", size = 16, line = list(width = 2)), hovertext = ~sprintf("%s: measured %.2f ppb", site, obs)) |>
      layout(barmode = "stack", xaxis = list(title = "Average hydrogen sulfide, 2025 (parts per billion)"), yaxis = list(title = ""), legend = list(orientation = "h", y = 1.15),
        margin = list(t = 30)) |> config(displayModeBar = FALSE) })
  output$rd_text <- renderUI({ d <- rd_dat(); d[, ch := 100 * (after / obs - 1)]; b <- d[which.min(ch)]; w <- d[which.max(ch)]
    msg <- if (all(abs(d$ch) < 0.05)) "Move a slider or press a button to see what changes. The black marks show today's measured averages."
      else sprintf("With these reductions the largest improvement is at %s, where the average falls by %.1f%%, and the smallest at %s, %.1f%%. Between %.0f%% and %.0f%% of today's average at these monitors is in the gray part the model cannot yet assign to a source, so these figures are the least improvement to expect, not the most.",
        b$site, -b$ch, w$site, -w$ch, 100 * min(d$rest / d$obs), 100 * max(d$rest / d$obs))
    if (input$rd_ref > 0) msg <- paste(msg, "The part of this change that comes from the refinery slider is uncertain, because the network cannot yet reliably determine how much hydrogen sulfide the refinery releases.")
    div(class = "alert alert-warning py-2 mt-2", tags$b("What your choices show: "), msg) })
  output$rd_tab <- renderTable({ d <- rd_dat()
    d[, .(Monitor = site, `Measured average (ppb)` = sprintf("%.2f", obs), `After the reductions (ppb)` = sprintf("%.2f", after), Change = sprintf("%.1f%%", 100 * (after / obs - 1)),
      `Share the model cannot assign` = sprintf("%.0f%%", 100 * rest / obs))] }, width = "100%")
  observeEvent(input$rd_p_hite, { updateSliderInput(session, "rd_hite", value = 50); updateSliderInput(session, "rd_ref", value = 0); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_ref, { updateSliderInput(session, "rd_hite", value = 0); updateSliderInput(session, "rd_ref", value = 50); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_both, { updateSliderInput(session, "rd_hite", value = 50); updateSliderInput(session, "rd_ref", value = 50); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_zero, { for (i in c("rd_hite", "rd_ref", "rd_asph")) updateSliderInput(session, i, value = 0) })
  # 7. What can satellites see?
  sat_geo <- local({ g <- SITE$geo; if (is.null(g)) return(NULL)
    hb <- g$hite_areas[kind == "plant_boundary"]; hb <- hb[osm_way_id == hb$osm_way_id[1]]
    pp <- g$p66_sources[source == "P66_TANKS_AREA"]
    p66 <- if (nrow(pp)) data.table(lon = c(pp$lon_min, pp$lon_min, pp$lon_max, pp$lon_max), lat = c(pp$lat_min, pp$lat_max, pp$lat_max, pp$lat_min)) else NULL
    sf <- as.data.table(g$suncor_fence); lon0 <- mean(range(sf$lon)); lat0 <- mean(range(sf$lat))
    km <- function(d, nm) { if (is.null(d) || !nrow(d)) return(NULL); d <- rbind(d[, .(lon, lat)], d[1, .(lon, lat)])
      data.table(x = (d$lon - lon0) * 111.32 * cos(lat0 * pi / 180), y = (d$lat - lat0) * 110.57, nm = nm) }
    list(polys = list(km(sf, "Suncor refinery"), km(hb, "Hite wastewater plant"), km(p66, "Phillips 66 terminal")),
      cher = c((-104.9639 - lon0) * 111.32 * cos(lat0 * pi / 180), (39.8074 - lat0) * 110.57)) })
  output$sat_plot <- renderPlotly({ req(sat_geo); r <- SAT[id == input$sat_inst]; req(nrow(r) == 1)
    half <- max(2.6, 0.75 * max(r$w, r$h)); cols <- c("#b2182b", "#2166ac", "#1b7837")
    p <- plot_ly()
    for (i in seq_along(sat_geo$polys)) { d <- sat_geo$polys[[i]]; if (is.null(d)) next
      p <- add_trace(p, data = d, x = ~x, y = ~y, type = "scatter", mode = "lines", fill = "toself", name = d$nm[1], line = list(color = cols[i], width = 1), fillcolor = paste0(cols[i], "55"), hoverinfo = "name") }
    p <- add_trace(p, x = sat_geo$cher[1], y = sat_geo$cher[2], type = "scatter", mode = "markers+text", text = "Cherokee power station", textposition = "middle left",
      marker = list(color = "black", size = 8, symbol = "diamond"), name = "Cherokee power station", hoverinfo = "name")
    px <- data.table(x = c(-1, 1, 1, -1, -1) * r$w / 2, y = c(-1, -1, 1, 1, -1) * r$h / 2)
    p <- add_trace(p, data = px, x = ~x, y = ~y, type = "scatter", mode = "lines", fill = "toself", name = "One satellite pixel", line = list(color = "#e66101", width = 2), fillcolor = "#e6610133", hoverinfo = "name")
    if (max(r$w, r$h) < 0.2) p <- add_annotations(p, x = 0, y = 0, text = sprintf("One pixel (%s) is this small", r$pixel), showarrow = TRUE, arrowhead = 2, ax = 60, ay = -50, font = list(color = "#e66101"))
    layout(p, xaxis = list(title = "Kilometers east of the refinery", range = c(-half, half), zeroline = FALSE),
      yaxis = list(title = "Kilometers north of the refinery", range = c(-half, half), scaleanchor = "x", zeroline = FALSE),
      legend = list(orientation = "h", y = -0.2), margin = list(t = 10)) })
  output$sat_card <- renderUI({ r <- SAT[id == input$sat_inst]; req(nrow(r) == 1)
    cls <- if (r$verdict == "Seen") "bg-success" else if (grepl("^Seen", r$verdict)) "bg-warning text-dark" else "bg-secondary"
    card(card_body(p(span(class = paste("badge", cls), r$verdict)),
      p(tags$b("One pixel covers: "), r$pixel), p(tags$b("Passes over: "), r$when), p(tags$b("Data we checked: "), r$used),
      p(tags$b("What we found: "), r$result), p(class = "mb-0", tags$b("What it cannot tell us: "), r$limit))) })
  output$sat_take <- renderUI({ r <- SAT[id == input$sat_inst]; req(nrow(r) == 1); big <- max(r$w, r$h)
    msg <- if (big >= 2) sprintf("One pixel of this satellite (%s) is larger than the refinery, and also takes in neighbors such as the wastewater plant, the power station or the highways. It can show that an area is polluted, but not which facility is responsible.", r$pixel)
      else if (big >= 0.3) sprintf("One pixel (%s) covers much of the refinery and reaches its neighbors, so nearby sources blur together.", r$pixel)
      else if (r$verdict == "Seen") sprintf("With pixels of %s this satellite can pick out a single flare. It sees heat, though, not the gases residents breathe.", r$pixel)
      else sprintf("The pixels (%s) are sharp enough to pick out a single tank or stack, yet nothing was seen. Sharp pixels are not enough: the release also has to be large enough for the sensor to detect, and the facilities here are below that size or close to it.", r$pixel)
    div(class = "alert alert-warning py-2 mt-2", tags$b("What your choice shows: "), msg) })
}
