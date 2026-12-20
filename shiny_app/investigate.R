# "Become an air pollution investigator": six interactive activities. Sourced by app.R after site_pages.R.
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
          sliderInput("rd_ref", "Suncor and Phillips 66 area, near-ground: reduction", 0, 100, 0, step = 5, post = "%"),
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
      quote_box(tags$b("Reducing emissions at the largest source may produce substantial improvements in some neighborhoods and relatively modest improvements in others.")),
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
        goto("hydrogen sulfide page", "H2S"), " under mobile peaks."))),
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
    div(class = "alert alert-warning py-2 mt-2", tags$b("What your choices show: "), msg) })
  output$rd_tab <- renderTable({ d <- rd_dat()
    d[, .(Monitor = site, `Measured average (ppb)` = sprintf("%.2f", obs), `After the reductions (ppb)` = sprintf("%.2f", after), Change = sprintf("%.1f%%", 100 * (after / obs - 1)),
      `Share the model cannot assign` = sprintf("%.0f%%", 100 * rest / obs))] }, width = "100%")
  observeEvent(input$rd_p_hite, { updateSliderInput(session, "rd_hite", value = 50); updateSliderInput(session, "rd_ref", value = 0); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_ref, { updateSliderInput(session, "rd_hite", value = 0); updateSliderInput(session, "rd_ref", value = 50); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_both, { updateSliderInput(session, "rd_hite", value = 50); updateSliderInput(session, "rd_ref", value = 50); updateSliderInput(session, "rd_asph", value = 0) })
  observeEvent(input$rd_p_zero, { for (i in c("rd_hite", "rd_ref", "rd_asph")) updateSliderInput(session, i, value = 0) })
}
