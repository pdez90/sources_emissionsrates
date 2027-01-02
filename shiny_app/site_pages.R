# Public-facing pages: Overview, the hydrogen sulfide story, Benzene, Methane, Suncor, Metro Water (Hite), Phillips 66, Public notifications,
# Violations, Health, patterns (openair figures), monitoring gaps and What have we learned. Sourced by app.R after its helpers are defined.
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
# nm("id"): a number quoted in the text, read from the table prep_site.R builds from results/ (site_numbers.R)
NUM <- if (is.null(SITE) || is.null(SITE$NUM)) NULL else SITE$NUM
ord <- function(i) { n <- as.integer(nm(i, 0)); paste0(n, if (n %% 100 %in% 11:13) "th" else c("th", "st", "nd", "rd", rep("th", 6))[n %% 10 + 1]) }
nm <- function(i, d = NULL) { r <- if (is.null(NUM)) NULL else NUM[id == i]; if (is.null(r) || !nrow(r)) return("n/a")
  formatC(r$value[1], format = "f", digits = if (is.null(d)) r$digits[1] else d, big.mark = ",") }
# In page text, {id} stands for nm("id"), {id|0} for it with no decimals and {id|ord} for an ordinal (52nd).
# fill_numbers() walks a finished page and fills them in, so a number sits inside its sentence without stray spaces.
fill_numbers <- function(x) {
  if (is.character(x)) { if (!any(grepl("{", x, fixed = TRUE))) return(x); at <- attributes(x)
    for (j in seq_along(x)) { m <- gregexpr("\\{[a-z0-9_]+(\\|[a-z0-9]+)?\\}", x[j])[[1]]; if (m[1] < 0) next
      for (k in unique(regmatches(x[j], list(m))[[1]])) { b <- strsplit(substr(k, 2, nchar(k) - 1), "|", fixed = TRUE)[[1]]
        if (is.null(NUM) || !b[1] %in% NUM$id) next
        v <- if (length(b) == 1) nm(b[1]) else if (b[2] == "ord") ord(b[1]) else nm(b[1], as.integer(b[2]))
        x[j] <- gsub(k, v, x[j], fixed = TRUE) } }
    attributes(x) <- at; return(x) }
  if (inherits(x, "shiny.tag")) { x$children <- lapply(x$children, fill_numbers); return(x) }
  if (is.list(x) && !inherits(x, "html_dependency") && !is.function(x)) { x[] <- lapply(x, fill_numbers); return(x) }
  x }
f0 <- function(x, d = 0) ifelse(is.na(x), "n/a", formatC(as.numeric(x), format = "f", digits = d, big.mark = ","))
sm <- function(k) if (is.null(SITE)) NULL else SITE$methane[[k]]
goto <- function(label, target) tags$a(href = "#", class = "goto", `data-target` = target, label)
GOTO_JS <- tags$script(HTML("$(document).on('click', 'a.goto', function(e) { e.preventDefault(); Shiny.setInputValue('goto', $(this).data('target'), {priority: 'event'}); window.scrollTo(0, 0); });"))
rgba <- function(hex, a) { v <- col2rgb(hex); sprintf("rgba(%d,%d,%d,%.2f)", v[1], v[2], v[3], a) }
page <- function(...) div(style = "max-width: 1150px;", ...)
step <- function(n, title, ...) card(card_header(tags$b(sprintf("%s. %s", n, title))), card_body(...))
fact <- function(value, label, sub = NULL) value_box(title = label, value = value, if (!is.null(sub)) p(sub), theme = "light")
ul <- function(...) tags$ul(lapply(list(...), tags$li))
UPDATED <- if (!is.null(SITE$built)) gsub(" +", " ", format(SITE$built, "%B %e, %Y", tz = "America/Denver")) else NULL
WORKING <- div(class = "text-muted small border-top pt-2 mt-4", tags$b("About this research. "),
  "This website presents preliminary findings from an ongoing University of Colorado Denver study. Results may change as",
  " additional measurements and analyses become available.", if (!is.null(UPDATED)) paste0(" Last updated ", UPDATED, "."))
# expandable section for technical detail; a short lead paragraph; the three-line guide under a figure
tech <- function(title, ...) accordion(open = FALSE, class = "mb-3", accordion_panel(title, ...))
finding <- function(value, label, sub = NULL) card(class = "bg-light", card_body(div(style = "font-size: 2.6rem; font-weight: 600; line-height: 1.1;", value),
  p(class = "mb-1", tags$b(label)), if (!is.null(sub)) p(class = "small text-muted mb-0", sub)))
rec_table <- function() tags$table(class = "table", style = "max-width: 1000px;",
  tags$thead(tags$tr(tags$th("Question"), tags$th("What our research suggests"))),
  tags$tbody(
    tags$tr(tags$td(tags$b("When should monitoring take place?")), tags$td("Include evenings, overnight hours and weekends.")),
    tags$tr(tags$td(tags$b("Where should monitoring take place?")), tags$td("At both industrial boundaries and residential neighborhoods.")),
    tags$tr(tags$td(tags$b("What should facilities report?")), tags$td("Emissions from relevant processes that may be absent from existing inventories, alongside more detailed operating records.")),
    tags$tr(tags$td(tags$b("How should residents be informed?")), tags$td("Notifications should reflect measured community air quality, not solely reported industrial events."))))
stat_table <- function(head, rows) tags$table(class = "table", style = "max-width: 1000px;",
  tags$thead(tags$tr(lapply(head, tags$th))), tags$tbody(lapply(rows, function(r) tags$tr(tags$td(tags$b(r[1])), lapply(r[-1], tags$td)))))
lead <- function(...) p(class = "lead", style = "max-width: 1000px;", ...)
takeaway <- function(look, found, unsure) div(class = "small mb-2", tags$b("What to look for: "), look, tags$br(),
  tags$b("What we found: "), found, tags$br(), tags$b("What remains uncertain: "), unsure)
quote_box <- function(...) tags$blockquote(class = "blockquote border-start border-4 ps-3 my-3", style = "max-width: 1000px; font-size: 1.1rem;", p(...))
COMBINED <- quote_box("Finding that wastewater treatment contributes substantially to sulfur pollution does not diminish concerns about petroleum refining.",
  " Different facilities release different pollutants, and protecting community health requires understanding and addressing their combined contributions.")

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
  h2("Where does air pollution in north Denver come from?"),
  h4(class = "text-muted", "Three facilities, three pollutants, three monitoring blind spots"),
  lead("Three major industrial facilities operate within two kilometers of one another in north Denver and Commerce City: a wastewater",
    " treatment plant, an oil refinery and a petroleum storage and distribution terminal. Thousands of people live in the surrounding",
    " neighborhoods of Globeville, Elyria-Swansea and Commerce City."),
  intro("When residents notice an unusual odor or experience poor air quality, identifying the source can be difficult. Several facilities",
    " release similar pollutants, and changing weather conditions influence where those pollutants travel and accumulate."),
  intro("We combined measurements from community air monitors, mobile laboratories, monitors at industrial boundaries and satellites",
    " to investigate three questions."),
  tags$ul(style = "max-width: 1000px;", tags$li("Which facilities contribute to different pollutants?"),
    tags$li("How much pollution do these facilities release?"), tags$li("What are existing monitoring systems missing?")),
  intro("Our findings suggest that the answers depend on what we measure, where we measure it and when we look. The three facilities are:"),
  tags$ul(style = "max-width: 1000px;",
    tags$li(goto(tags$b("Metro Water Recovery's Hite Treatment Facility"), "Hite"), ", which treats wastewater from across the Denver metropolitan area."),
    tags$li(goto(tags$b("Suncor's Commerce City refinery"), "Suncor"), ", which processes crude oil into fuels."),
    tags$li(goto(tags$b("Phillips 66's Denver Terminal"), "P66"), ", which stores and distributes petroleum products.")),
  div(class = "alert alert-secondary", style = "max-width: 1000px;", "This website presents historical air monitoring data and preliminary research findings from an ongoing",
    " University of Colorado Denver study. It does not provide real-time air-quality warnings or emergency notifications."),
  h3("What we found"),
  layout_column_wrap(width = 1/4,
    finding("{stag_top1_pct}%", "Hydrogen sulfide builds up when winds are weak",
      "About four out of five of the highest hourly hydrogen sulfide readings came when winds were very weak (each monitor's highest 1% of hours; eight community monitors, April to December 2025; wind below 0.8 m/s). Winds were that weak in only {stag_hours_pct}% of all monitored hours."),
    finding("{ep_night_pct}%", "Most elevated hydrogen sulfide episodes begin at night",
      "At one monitor, the one nearest Hite, {ep_night_pct}% of the {ep_n} elevated episodes (above 10 parts per billion) began between 6 pm and 8 am (April to December 2025). The figure describes when episodes started, at that monitor only. Routine daytime surveys cannot see them."),
    finding("2\u00d7", "Benzene has remained elevated along Suncor's southern boundary since 2018",
      "Since 2018, benzene has been consistently about twice as high along Suncor's southern boundary as along the rest of its perimeter."),
    finding(paste("0 of", N_SC), "Satellites did not detect methane that ground measurements suggest is substantial",
      paste0("None of the ", N_SC, " available satellite observations detected a plume from Hite, despite ground-based estimates of hundreds of kilograms an hour.",
        if (is.null(HID1)) "" else sprintf(" Our simulations suggest a single steady source above about %s kilograms an hour would very likely have been seen; the same amount spread across the plant could be missed.", f0(HID1$rate_95pct_chance_kg_hr)),
        " This is a small number of observations and does not show that satellites generally miss wastewater methane."))),
  h3("Become an air pollution investigator"),
  card(class = "bg-light", card_body(p(tags$b("Try it yourself. "), "Change the weather and watch pollution travel, see why pollution can build up at night, work out which source is responsible, plan your own monitoring campaign, see what satellites can and cannot detect",
    " and test what would happen if facilities reduced their emissions."), p(class = "mb-0", goto(tags$b("Open the interactive activities"), "Investigate")))),
  h3("Different facilities, different pollution concerns"),
  stat_table(c("Facility", "What we found", "What remains uncertain"), list(
    c("Metro Water Recovery (Hite)", "An identifiable source of hydrogen sulfide, with substantial methane emissions. Its hydrogen sulfide emissions relative to the refinery remain uncertain.",
      "Which wastewater treatment processes account for these emissions."),
    c("Suncor refinery", "A persistent benzene hotspot near the southern tank farm, and signs of ground-level hydrogen sulfide emissions in the surrounding industrial area.",
      "How much hydrogen sulfide comes specifically from the refinery, and how much leaves through stacks and flares."),
    c("Phillips 66 terminal", "Benzene detected along its own northern boundary, most often with wind from inside the terminal.",
      "How much the terminal emits. We have no independent estimate, and its measurements are hard to separate from its neighbors."))),
  quote_box(tags$b("Emissions, exposure and health risk are three different things."), " A facility that emits more of one pollutant does not necessarily pose a greater overall health risk.",
    " Understanding community exposure requires examining multiple pollutants, their toxicity, and where and when people encounter them."),
  h4("Why this matters"),
  quote_box(tags$b("The facility that releases the most of one pollutant is not necessarily the one that matters most where people live,",
    " and the hours when pollution is highest are often the hardest to investigate.")),
  intro("Different monitoring systems miss different aspects of industrial air pollution. Even combining community monitors, mobile",
    " laboratories, fence measurements and satellites does not necessarily tell us which sources are responsible for the",
    " concentrations residents experience. The three facilities here are the focus of this study, not the only possible sources."),
  tableOutput("ov_frame"),
  card(full_screen = TRUE, card_header("The three facilities and the monitors"), plotlyOutput("ov_map", height = "520px"),
    takeaway("how close the three facilities are to each other, and where the monitors (black points) stand around them.",
      "the wastewater plant, the refinery and the fuel terminal all sit within about two kilometers, with neighborhoods on every side.",
      "from one monitor, two facilities can lie in almost the same direction, so wind direction alone often cannot tell them apart.")),
  h3("How much does each facility emit?"),
  intro("These are estimates from measurements in the surrounding air, not figures reported by the facilities. Each depends on a",
    " model of how air carries pollution, so treat them as approximate."),
  layout_column_wrap(width = 1/4,
    fact(paste0("~", f0(HITE_H2S), " metric tons a year"), "Hydrogen sulfide from Hite (2025)",
      paste0("Estimated from community monitoring data (statistical interval ", nm("hite_ref_lo"), " to ", nm("hite_ref_hi"), "; about ", nm("hite_wide_lo"), " to ", nm("hite_wide_hi"), " once errors in wind, plume spread and background are included). Wastewater treatment appears to be an important source. About ", round(HITE_H2S/1.93), " times the 1.9 metric tons reported for the plant's energy-generating equipment: the inventory covers a smaller set of processes, a coverage gap and not by itself evidence of under-reporting.")),
    fact("Cannot tell", "Hydrogen sulfide from the refinery, fuel terminals, sewers and other sources",
      paste0("How much hydrogen sulfide does Suncor release? We cannot yet reliably answer this question. Our model produced similar estimates at locations where no major hydrogen sulfide source is known to exist. This means the existing monitoring network cannot reliably determine how much hydrogen sulfide comes from the refinery. In simulations, the refinery would have to release roughly ", nm("sun_det"), " metric tons a year before this network detected it reliably, so smaller emissions cannot be ruled out. It does not mean that the refinery releases no hydrogen sulfide.")),
    fact(if (is.null(CAR) || is.null(VAN)) "n/a" else sprintf("~%s and ~%s kg an hour", f0(VAN$Q_tpy / 8.76), f0(CAR$Q_median)), "Methane from Hite, two approaches",
      "Daytime state mobile laboratory surveys (2023-2025) give the lower figure; car-based surveys in October 2025 give the higher one. They differ by about 2.5 times because they sampled different seasons, times of day and parts of the plant, with different wind records. Neither is a year-round average. Hite has no methane inventory."),
    fact(if (is.null(BZ)) "n/a" else sprintf("~%s metric tons a year", f0(BZ$Q_suncor_tpy, 1)), "Benzene from Suncor near ground level",
      if (is.null(BZ)) NULL else sprintf("From the fence samplers (range %s to %s). Depends on the model, and misses releases from tall stacks and flares. Suncor reports 1.6 to 2.2 metric tons a year in total, about half of it from stacks, so the two figures do not cover the same releases.", f0(BZ$Q_lo, 1), f0(BZ$Q_hi, 1)))),
  p(goto("Compare our estimates with reported and permitted emissions", "Learned")),
  COMBINED,
  h3("What should change?"),
  quote_box("The effectiveness of emission controls should ultimately be evaluated by whether air quality improves where people live."),
  rec_table(),
  p(goto("See what additional monitoring and reporting would help", "Change")),
  h3("Explore"),
  layout_column_wrap(width = 1/3,
    card(card_header("What is in the air?"), card_body(ul(goto("Hydrogen sulfide: why is it highest at night?", "H2S"), goto("Benzene: a persistent hotspot", "Benzene"),
      goto("Methane: why didn't satellites see it?", "Methane")))),
    card(card_header("What does it mean for people?"), card_body(ul(goto("What do these measurements mean for health?", "Health"),
      goto("Do industrial alerts tell residents when pollution is high?", "Alerts"), goto("Violations and enforcement", "Violations")))),
    card(card_header("What should change?"), card_body(ul(goto("What are monitoring systems missing?", "Questions"), goto("What should change?", "Change"),
      goto("What have we learned?", "Learned"))))),
  WORKING)

# ============================== Hydrogen sulfide (story; the technical tabs are in app.R) ==============================
h2s_story_ui <- page(
  h2("Why are hydrogen sulfide concentrations highest at night?"),
  h4(class = "text-muted", "Pollution can accumulate when the air is still"),
  lead("Hydrogen sulfide (H2S) is a gas with a characteristic rotten-egg odor. It can be released during wastewater treatment,",
    " petroleum refining and other industrial processes."),
  intro("Community monitors in north Denver frequently recorded elevated H2S at night. At the monitor nearest the wastewater plant,",
    " {ep_night_pct}% of the {ep_n} episodes above 10 parts per billion (April to December 2025) began between 6 pm and 8 am."),
  intro("One reason is that the atmosphere behaves differently after sunset. During the day, sunlight warms the ground and",
    " encourages air to mix vertically. At night, a shallow layer of air can form near the ground, allowing pollution to",
    " accumulate even when facilities continue emitting at the same rate. So a high concentration at night does not necessarily",
    " mean that a facility is emitting more: less mixing is enough."),
  p(goto("Try it yourself: move through a day and watch the air near the ground change", "Investigate")),
  h4("When pollution is highest, its source is hardest to identify"),
  intro("Across eight community monitors between April and December 2025, periods with very little wind (below 0.8 meters per second) accounted for:"),
  layout_column_wrap(width = 1/3,
    finding("{stag_hours_pct}%", "of monitoring hours"),
    finding("{stag_enh_pct}%", "of hydrogen sulfide above background levels"),
    finding("{stag_top1_pct}%", "of the highest 1% of hourly concentrations")),
  intro("When winds are steady, we can use their direction and speed to help identify where pollution originated. When winds are",
    " weak or variable, emissions from several sources can accumulate and mix together."),
  quote_box("Some of the pollution episodes of greatest concern to residents are also the most difficult to trace."),
  h4("Which facilities contribute the most?"),
  tableOutput("h2s_fac"),
  intro("Our measurements suggest that wastewater treatment is an important source of H2S, and that its facility-wide emissions are not",
    " fully represented in existing inventories. The reported figure covers only the plant's energy-generating equipment, so the difference",
    " is a gap in what the inventory covers, not by itself evidence of under-reporting."),
  intro(tags$b("How much hydrogen sulfide does Suncor release? "), "We cannot yet reliably answer this question. Our model produced similar estimates at locations where no major hydrogen sulfide source is known to exist. This means the existing monitoring network cannot reliably determine how much hydrogen sulfide comes from the refinery. In simulations, the refinery would have to release roughly {sun_det} metric tons a year before this network detected it reliably, so smaller emissions cannot be ruled out.",
    " The network also cannot see releases from tall stacks and flares. ", tags$b("It does not mean that the refinery releases no hydrogen sulfide."),
    " Contributions from fuel terminals, sewers and other sources also remain unresolved."),
  intro("Each facility's contribution to neighborhood air quality also depends on its location, the weather and how emissions are released.",
    " Pollution that builds up in still air is not assigned to any facility in these estimates."),
  h4("How certain are these estimates?"),
  intro("Several independent analyses support the conclusion that Hite releases about 20 to 25 metric tons of H2S a year. The precise",
    " amount remains uncertain because different models represent the movement of pollution through the atmosphere differently,",
    " especially at night."),
  h4("What would help"),
  tags$ul(style = "max-width: 1000px;",
    tags$li("Monitoring at night. Every routine state mobile laboratory drive in this record was between 7 am and 5 pm. Weekday working hours account",
      " for only about {work_hours_pct}% of the H2S concentration that our analysis attributes to Hite at the monitors."),
    tags$li("Local wind measurements at more monitors. These could improve source attribution, although some still-air episodes may remain impossible to trace."),
    tags$li("Reference-grade instruments. In our side-by-side comparison, the original low-cost sensors recorded about 70% of the increase above",
      " background that a reference instrument measured in plumes, and they give unstable emission estimates.")),
  p(goto("What does this mean for health?", "Health"), " \u00b7 ", goto("See daily and seasonal patterns", "Patterns"), " \u00b7 ", goto("Metro Water Recovery (Hite)", "Hite")))

# ============================== Benzene ==============================
# action level and health benchmarks answer different questions (used on the Benzene and Health pages); numbers from step 131
UGM3 <- HTML("&micro;g/m&sup3;")
bz_two_questions <- function(id) { BH <- SITE$benz_health; if (is.null(BH$deltac)) return(NULL)
  card(card_header("Two different questions: the refinery action level and health benchmarks"), card_body(
    p("EPA's refinery fenceline rule compares the ", tags$em("difference"), " between the highest and lowest Method 325 samplers,",
      " averaged over a rolling year, with an action level of 9 ", UGM3, ". That difference has never come close: the highest",
      " rolling-year value since 2018 is ", sprintf("%.1f ", max(BH$deltac$max_rolling26, na.rm = TRUE)), UGM3,
      ". The action level is a trigger for finding and fixing leaks, not a health limit."),
    p("Health screening asks a different question: how much benzene people breathe over time, from all sources together.",
      " A refinery can stay well below its fenceline action level while the surrounding air still warrants health-risk evaluation."),
    p(tags$b("Why no community numbers here? "), "We have withdrawn the comparison of annual benzene at the community monitors with health benchmarks while we check the data.",
      " The benzene baseline at four monitors shifts in steps of 1 to 4 parts per billion between months, which looks like an instrument effect and has not yet been explained",
      " by the network operator. We will restore the comparison once it is resolved."))) }

benzene_ui <- page(
  h2("A persistent benzene hotspot near Suncor's southern boundary"),
  lead("Benzene is a cancer-causing chemical found in crude oil and gasoline. It can enter the air during petroleum refining,",
    " storage, transportation and fuel distribution."),
  intro("Since 2018, samplers along Suncor's southern boundary have consistently recorded higher benzene than samplers elsewhere",
    " along the refinery fence."),
  card(full_screen = TRUE, card_header("Where benzene is measured around the refinery and terminal"), plotlyOutput("bz_map", height = "560px"),
    takeaway("the darker sampler points along the refinery's southern edge, next to the tank farm and the two fuel terminals.",
      "the four southern samplers average about twice the rest of the fence.",
      "the map shows where benzene is highest, not which tank or piece of equipment it comes from."),
    note("Fence samplers (EPA Method 325) colored by their 2018-2026 average (\u00b5g/m\u00b3). Phillips 66 fence paths colored by how often benzene",
      " was detected. Community monitors colored by their 2025 average (ppb).")),
  h4("How much higher?"),
  layout_column_wrap(width = 1/2,
    card(card_header("Which parts of the refinery boundary consistently have the highest benzene?"), plotlyOutput("bz_m325", height = "360px"),
      takeaway("the gap between the red line (the four southern samplers) and the gray line (all the others).",
        "the southern samplers read about twice the rest in every year since 2018.",
        "whether the benzene comes from Suncor's south tank farm or the neighboring terminals, and from which equipment."),
      note("The four south samplers (FL6, FL7, FL8, FL10) face Suncor's south tank farm and the NuStar and Phillips 66 terminals.")),
    card(card_body(
      p("In every year since 2018, benzene at the four southern samplers has been about ", tags$b("twice"), " that measured along the rest of the refinery fence."),
      p("Independent measurements from Colorado's mobile air monitoring laboratories were consistent with this pattern: higher benzene near the",
        " southern samplers than near the others on about three days in four (typically 0.50 against 0.20 parts per billion)."),
      p("The vans did not drive within 250 meters of the south tanks, so this supports the pattern without confirming it."))) ),
  h4("Where is the benzene coming from?"),
  intro("Several petroleum storage facilities sit next to the hotspot: Suncor's southern tank farm, the NuStar terminal and the Phillips 66",
    " terminal. The fence samplers point to this area as a whole. In our analysis the pattern is explained by benzene from Suncor,",
    " and adding Phillips 66 as a separate source does not change that, but the neighboring terminals are too close to rule out."),
  card(card_header("Phillips 66 fence: how often benzene is detected, by month"), plotlyOutput("bz_p66", height = "360px"),
    takeaway("the jump at the dashed line (August 2025).",
      "detections on the terminal's north fence rose from 0-10% to 15-34% of values.",
      "the rise also appears when we count only readings well above the detection limit, so a more sensitive monitor does not explain it. The analyzer software and hardware were updated and the state approved a change to a tank's emission controls in the same summer, so we cannot yet tell whether benzene levels rose or the software began calculating concentrations differently."),
    note("Share of valid 5-minute values above the level the instrument can measure reliably. Dashed line: August 2025, when the state approved taking tank T201 off the vapor",
      " combustion unit and, after a monitoring fault, the analyzer software and hardware were updated. ", goto("More on Phillips 66", "P66"))),
  h4("Can we identify the leaking equipment?"),
  intro("Not yet. We can identify areas where benzene is consistently elevated. Identifying the individual tanks, valves or other",
    " equipment responsible requires more detailed measurements inside the fence."),
  card(card_header("What the fence samplers cannot see"), card_body(
    p("The fence samplers sit about 1 to 2 m above the ground, so they mostly measure near-ground releases such as tank",
      " and equipment leaks. Hot or tall releases from flares, heaters, the catalytic cracker and other stacks rise above them and",
      " reach the ground farther away, often a kilometer or more downwind. Fence-based estimates therefore describe",
      " near-ground sources only, and larger elevated plumes are missed. Suncor's own report to EPA puts about half of its benzene",
      " (1.10 of 2.17 metric tons in 2024) in stack releases."))),
  h4("What does this mean for nearby residents?"),
  intro("Measurements along an industrial fence help identify potential emission sources. Community monitors give a better indication",
    " of outdoor concentrations in surrounding neighborhoods. Both are needed to understand how industrial emissions affect",
    " residential air quality."),
  bz_two_questions("bzq"),
  card(card_header("Benzene at the community monitors, 2025"), DTOutput("bz_ccnd"),
    note("Hourly values in parts per billion. Compare with health benchmarks on the ", goto("health page", "Health"), ".")),
  tech("Technical detail: how much benzene do the fence samplers imply Suncor emits?",
    p(sprintf("A model that explains each sampler's two-week value by sampler and period effects plus Suncor's modeled footprint (the area from which pollution could reach each sampler) gives %s t/yr (%s-%s) of benzene from Suncor; shuffled-period placebos give at most %s t/yr. Adding Phillips 66 and Hite as sources leaves Suncor unchanged and gives both zero.",
      f0(BZ$Q_suncor_tpy, 2), f0(BZ$Q_lo, 2), f0(BZ$Q_hi, 2), f0(BZ$shuffled_p95, 2))),
    p(tags$b("Why is this lower than what Suncor reports? "), "Suncor reported 2.2 t/yr of benzene to air for 2024 and 1.6 t/yr for 2025 (EPA Toxics Release Inventory),",
      " and about 2 t/yr in the 2023 National Emissions Inventory. The two numbers do not cover the same releases. In the 2024 report about half (1.1 t/yr) left through stacks,",
      " which rise above the fence samplers, and about half (1.1 t/yr) came from leaks, tanks and other equipment close to the ground. Our estimate sees only that",
      " near-ground part, and only the share that passes the samplers on a two-week average. Set against the near-ground half, our estimate is lower but within about a",
      " factor of two, which is inside the uncertainty of the model. We do not read the gap as evidence of over- or under-reporting."),
    p("The estimate cannot say which tanks or units the benzene comes from: the model has no spatial resolution inside the fence.",
      " Other model set-ups give different values, so this figure is model-dependent."),
    p("Benzene is measured four ways here: Suncor's EPA Method 325 passive samplers around the refinery fence (two-week averages since 2018),",
      " the open-path fence systems (instruments that measure pollution along a beam of light) at Suncor and Phillips 66 required by",
      " Colorado House Bill 21-1189 (5-minute values since 2024), six community monitors (2025) and the state's mobile laboratories (2023-2025).")),
  WORKING)

# ============================== Methane ==============================
# one concentrated plume against the same total from six sources (schematic, not data)
PLUME_SVG <- local({
  wedge <- function(x, y, len, half, op) sprintf('<polygon points="%s,%s %s,%s %s,%s" fill="#b2182b" opacity="%s"/>', x, y, x + len, y - half, x + len, y + half, op)
  dot <- function(x, y) sprintf('<circle cx="%s" cy="%s" r="5" fill="#222"/>', x, y)
  plant <- function(x) sprintf('<rect x="%s" y="70" width="150" height="150" rx="6" fill="#eef2f5" stroke="#8a97a3"/><text x="%s" y="238" font-size="13" fill="#555" text-anchor="middle">wastewater plant</text>', x, x + 75)
  one <- paste0(plant(30), wedge(105, 145, 300, 70, 0.75), dot(105, 145))
  ys <- c(90, 112, 134, 156, 178, 200); xs <- c(60, 130, 85, 150, 70, 120) + 490
  six <- paste0(plant(520), paste0(mapply(function(x, y) paste0(wedge(x, y, 110, 16, 0.22), dot(x, y)), xs, ys), collapse = ""))
  card(card_header("The same amount of methane, released two ways"), card_body(HTML(paste0(
    '<svg viewBox="0 0 860 300" role="img" aria-label="One large methane plume compared with six small plumes of the same total" style="width:100%;max-width:860px;height:auto;font-family:inherit">',
    '<text x="215" y="30" font-size="17" font-weight="600" text-anchor="middle">One concentrated source</text>',
    '<text x="215" y="52" font-size="13" fill="#555" text-anchor="middle">600 kg an hour from one point</text>',
    '<text x="645" y="30" font-size="17" font-weight="600" text-anchor="middle">Six smaller sources</text>',
    '<text x="645" y="52" font-size="13" fill="#555" text-anchor="middle">100 kg an hour each: the same total</text>',
    '<line x1="430" y1="15" x2="430" y2="285" stroke="#ccc" stroke-dasharray="4 4"/>',
    one, six,
    '<text x="215" y="278" font-size="15" font-weight="600" fill="#b2182b" text-anchor="middle">Strong plume: a satellite is likely to see it</text>',
    '<text x="645" y="278" font-size="15" font-weight="600" fill="#555" text-anchor="middle">Faint plumes: each can fall below what a satellite detects</text>',
    '<text x="250" y="84" font-size="12" fill="#555">wind</text><line x1="225" y1="90" x2="285" y2="90" stroke="#555"/><polygon points="285,86 293,90 285,94" fill="#555"/>',
    '</svg>')),
    note(sprintf("Illustration, not measured data. In our simulations of the %s satellite passes over Hite, 600 kg an hour spread across six or more sources had only a %s%% chance of being detected even once.",
      N_SC, f0(100 * P600_6))))) })

methane_ui <- page(
  h2("Why didn't satellites detect methane from Denver's largest wastewater treatment plant?"),
  lead("Methane is a powerful greenhouse gas. Wastewater treatment plants produce methane as microorganisms break down organic",
    " material in wastewater and sewage sludge."),
  intro("At Hite, much of this methane is captured and burned to make electricity and heat. Some may escape during treatment, storage",
    " and handling. Hite has no facility-wide methane inventory: it does not report to EPA's Greenhouse Gas Reporting Program,",
    " and its air permits do not quantify methane."),
  h4("What did we measure on the ground?"),
  intro("During daytime surveys, the state's mobile laboratories recorded substantially higher methane downwind of Hite than in",
    " comparison areas away from both facilities."),
  layout_column_wrap(width = 1/2,
    fact(if (is.null(CH4_HITE)) "n/a" else sprintf("+%s parts per billion", f0(CH4_HITE$ch4_excess_minus_control_ppb)), "Downwind of Hite: average increase above comparison measurements",
      if (is.null(CH4_HITE)) NULL else sprintf("Range %s to %s, %d survey days. A clear signal.", f0(CH4_HITE$lo), f0(CH4_HITE$hi), CH4_HITE$days)),
    fact(if (is.null(CH4_SUN)) "n/a" else sprintf("+%s parts per billion", f0(CH4_SUN$ch4_excess_minus_control_ppb)), "Downwind of Suncor: average increase above comparison measurements",
      if (is.null(CH4_SUN)) NULL else sprintf("Range %s to %s, %d survey days. Cannot be reliably distinguished from background variation.", f0(CH4_SUN$lo), f0(CH4_SUN$hi), CH4_SUN$days))),
  h4("How much methane could Hite be releasing?"),
  intro(if (is.null(CAR) || is.null(VAN)) "Ground-based approaches suggest emissions on the order of hundreds of kilograms per hour." else
    sprintf("Different ground-based approaches suggest emissions on the order of hundreds of kilograms per hour. Our analysis of the state mobile laboratory measurements gives approximately %s kilograms per hour. Car-based surveys in October 2025 give a higher estimate of approximately %s kilograms per hour.",
      f0(VAN$Q_tpy / 8.76), f0(CAR$Q_median)),
    " The difference illustrates the uncertainty in estimating a facility's emissions from measurements collected at different",
    " times and places. For scale, a steady 200 kilograms per hour is about 1,750 metric tons a year."),
  h4("Why didn't satellites see it?"),
  intro(paste(N_SC, "available satellite observations detected no methane plume from Hite."),
    " Satellites are more likely to detect a large, concentrated release than the same amount of methane spread across several",
    " wastewater treatment processes. They can also miss releases that come and go between satellite passes."),
  PLUME_SVG,
  quote_box("A satellite passing over a facility without detecting a plume does not establish that the facility is emitting little or no methane."),
  tech("Technical details: the analysis, step by step",
  navset_card_tab(
    nav_panel("1. Fingerprint",
      intro("Step one asks whether methane separates the two big neighbors at all. Every 5-second reading from CDPHE's vans",
        " (Feb 2023 - Jun 2025) was classed by wind: downwind of Hite only, of Suncor only, of both, or of neither (control,",
        " more than 60 degrees off both). Enhancements are measured above a rolling baseline within each lab-day; known",
        " methane hotspots elsewhere are masked. Bars show the excess over the control with 95% day-block bootstrap intervals."),
      plotlyOutput("mt_contrast", height = "400px"),
      takeaway("which bars stand clear of zero.",
        if (is.null(CH4_HITE) || is.null(CH4_SUN)) "a clear methane signal downwind of Hite and none that can be distinguished downwind of Suncor." else
          sprintf("methane is about %s parts per billion higher downwind of Hite than in comparison areas; downwind of Suncor the increase (about %s) cannot be told from background.",
            f0(CH4_HITE$ch4_excess_minus_control_ppb), f0(CH4_SUN$ch4_excess_minus_control_ppb)),
        "these are daytime surveys only, so they say nothing about nights."),
      note("Masking variants test whether other methane sources (a hotspot north-west of Hite, an ethane-bearing stretch to the",
        " west-north-west and a rail and river corridor) drive the result. The Hite signal survives all of them; rotating the wind",
        " by 15 degrees either way leaves it at +46 to +49 ppb. The ratio of methane to H2S excess is higher downwind of Hite than",
        " of Suncor, as expected for wastewater.")),
    nav_panel("2. Five estimates",
      intro("Step two turns enhancements into an emission rate. The approaches differ in season, time of day and assumptions,",
        " so their spread is informative, not just noise."),
      plotlyOutput("mt_forest", height = "420px"),
      takeaway("where the ranges of the different approaches overlap.",
        "every approach puts Hite's methane at hundreds of kilograms per hour.",
        "the approaches differ by more than a factor of two, because they sample different seasons, times of day and parts of the plant."),
      tableOutput("mt_methods")),
    nav_panel("3. Satellites",
      takeaway("how the chance of detection falls as the same total is split among more sources.",
        "one large source would very likely have been seen; the same amount from six or more sources often would not.",
        "how Hite's methane is actually divided among its basins, digesters and gas system."),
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
      takeaway("where Hite sits among other large wastewater plants.",
        "for the amount of wastewater it treats, Hite's measured methane is within the range found at other large plants.",
        "few plants have been measured this way, and methods differ between studies."),
      h5("How much digester gas could be escaping?"),
      p("Hite burns its digester gas in a cogeneration plant (EIA-923 plant 10180), about 1,300 kg of methane per hour in 2023-2025.",
        " If every measured kilogram came from the biogas system (an upper bound, since basins and sewers also emit), the measured",
        " rates would correspond to these loss fractions:"),
      tableOutput("mt_loss"),
      note("Recent work (Li et al. 2026, Nature Sustainability) puts the leakage at which biogas recovery stops being a climate",
        " benefit at roughly 2-10%. See ", goto("Metro Water Recovery", "Hite"), " for the plant's switch from cogeneration to renewable natural gas.")),
    nav_panel("Suncor's methane",
      intro("Suncor's HB21-1189 fenceline includes open-path methane. With east winds, the west (downwind) fence reads more",
        " than the east (upwind) fence; with modeled footprints that gives an emission rate. A factor analysis that separates the",
        " refinery's hydrocarbon signature from methane that travels with ammonia (likely from elsewhere) gives a lower bound."),
      tableOutput("mt_suncor"),
      note("Suncor reports greenhouse gases to EPA (GHGRP facility 1007923), mostly carbon dioxide from combustion.")))),
  WORKING)

# ============================== Suncor ==============================
suncor_ui <- page(
  h2("Suncor refinery: what reaches the surrounding community?"),
  lead("Suncor's Commerce City refinery processes crude oil into gasoline, diesel and other petroleum products. Air pollutants can",
    " be released through smokestacks, storage tanks, wastewater treatment systems, flares and leaking equipment."),
  intro("Different monitoring systems capture different parts of these emissions. Stack monitors measure gases from selected",
    " equipment, fence monitors measure concentrations around the property boundary, and community monitors measure outdoor air",
    " in surrounding neighborhoods."),
  intro("We examined these records together to understand where emissions originate and whether reported industrial events coincide",
    " with elevated community pollution."),
  card(card_header(tags$b("In brief")), card_body(tags$ul(
    tags$li(tags$b("What happens here: "), "crude oil is refined in three plants just north of the Phillips 66 and NuStar terminals and south-east of Hite."),
    tags$li(tags$b("What it can release: "), "sulfur dioxide, hydrogen sulfide, benzene and other fuel vapors, and methane."),
    tags$li(tags$b("What is reported: "), "about 2 metric tons of benzene and 2.3 to 2.6 metric tons of hydrogen sulfide a year."),
    tags$li(tags$b("What we measured: "), "a persistent benzene hotspot on the southern fence; refinery hydrogen sulfide emissions that remain unresolved: the model produced",
      " similar estimates at locations where no major source is known to exist; no statistically detectable increase in hydrogen sulfide at the nearest community monitor during reported sulfur-related incidents."),
    tags$li(tags$b("What remains uncertain: "), "which equipment the benzene comes from, how much leaves through tall stacks and flares that fence monitors miss,",
      " and how to separate the refinery from its neighbors."),
    tags$li(tags$b("What would help: "), "measurements inside the fence, monitoring that reaches elevated plumes, and emission reports split by process for every year.")))),
  h4("The public record, step by step"),
  step(1, "Permits and excess-emission reports",
    p("The refinery runs under Colorado Title V operating permits (96OPAD120 and related) with continuous emission monitors (CEMS)",
      " on flares, fuel gas and the sulfur recovery unit. When a limit is exceeded, Suncor files an excess-emission report.",
      " The chart counts sulfur-related events: deviations listed in the 2018-2023 quarterly reports, and three-hour periods",
      " with CEMS H2S above 162 ppmv in 2025-2026 (the fuel-gas limit, computed from the public CEMS data)."),
    plotlyOutput("su_events", height = "340px"),
    takeaway("how the number of sulfur-related events changes from year to year within each record.",
      "we found no statistically detectable increase in hydrogen sulfide at the nearest community monitor during these events (step 6).",
      "the two records count events differently, and 2024 is incomplete in both."),
    note("The two sources are counted differently, so compare years within a source, not across them. 2024 is incomplete in both.")),
  step(2, "Monthly reportable-event summaries",
    p("Suncor publishes a summary of each month's 'Tier 3' environmental events. A typical entry (23 May 2025): the Plant 1 main",
      " flare's net heating value fell below the 270 Btu/scf permit floor for about 1.5 hours after operators switched the",
      " supplemental gas valves to manual. Each summary ends by stating that the community monitors within three miles did not",
      " detect levels above acute health guidelines and that the fenceline saw no increase."),
    p("Those statements are consistent with what we find (step 6): no statistically detectable increase in hydrogen sulfide at the",
      " nearest community monitor during reported incidents. They do not mean the refinery adds nothing between events.")),
  step(3, "Community notifications",
    p("Suncor sends text and email alerts for flaring, smoke, odor and maintenance (sign up through the refinery's Everbridge",
      " notification page). Since mid-2025 most alerts are about maintenance and start-ups."),
    DTOutput("su_notif")),
  step(4, "Fenceline monitoring (HB21-1189)",
    p("Since October 2024 Suncor runs open-path analyzers along its fence (paths A1 to E2), reporting H2S, benzene, methane,",
      " butane and other gases every 5 minutes on a public portal. During the 2026 flaring and maintenance alert windows the",
      " fence monitors recorded butane about 12% higher than on other days, although the uncertainty in this estimate (-0.5% to +29%) includes the possibility of",
      " no increase. We found no corresponding increase in benzene or hydrogen sulfide. The open-path benzene readings",
      " scatter by roughly 20 to 40 ppb either side of zero at 5 minutes, so they cannot be compared with health benchmarks",
      " (the acute benzene benchmark is 8.5 ppb); the ", goto("Health benchmarks", "Health"), " page uses the community monitors instead."),
    tableOutput("su_alerts")),
  step(5, "EPA Method 325 benzene",
    p("Federal refinery rules require two-week passive benzene samplers around the fence. The four south samplers have read",
      " above the rest in all but one two-week period since 2018 (about twice as high). ", goto("See the benzene page", "Benzene"), "."),
    p("The samplers stand about 1 to 2 m above the ground, so they mainly catch near-ground leaks. Larger, elevated plumes from",
      " flares, heaters and stacks pass over them and come down farther away, so the fenceline estimate is a partial (near-ground)",
      " figure, not the refinery's total.")),
  step(6, "What community monitors recorded",
    h6("How much hydrogen sulfide does Suncor release?"),
    p(tags$b("We cannot yet reliably answer this question. "), "The community network has not detected hydrogen sulfide from Suncor. Our model produced similar estimates at locations where no major",
      " hydrogen sulfide source is known to exist, which means the existing monitoring network cannot reliably determine how much hydrogen sulfide comes from the refinery.",
      tags$b(" It does not mean that the refinery releases no hydrogen sulfide.")),
    p("How large would the refinery's emissions have to be before this network saw them? In simulations using the 2025 weather and monitor locations, with the wastewater plant emitting as estimated,",
      " the refinery would have to release roughly {sun_det} metric tons a year ({sun_det_lo} to {sun_det_hi}) to be detected in 80% of years. A release of {sun_apparent} metric tons a year, the figure the network analysis returned, would be detected in only {sun_power_pct}% of years.",
      " If the emissions are spread across the refinery and not concentrated at one point, even 40 metric tons a year would often go undetected. Smaller emissions therefore cannot be ruled out, and the network does not show them either.",
      " The threshold also depends on the wastewater plant, whose plume reaches the same monitors: it would be about {sun_det_h0} metric tons a year if the plant released nothing and about {sun_det_h30} if the plant released 30."),
    p(tags$b("Why does the calculation produce a refinery figure at all? "), "We ran the same calculation on simulated years in which the refinery released nothing. With a steady background it reported a refinery signal in about {zero_fp_ideal}% of years, the rate expected by chance.",
      " Once the background had a night-time peak, as the real air does, it reported one in {zero_fp_night}% of years. The method removes only part of the daily cycle, and the remainder is assigned to the refinery."),
    p(tags$b("Would one more monitor help? "), "In simulations, one added reference-grade monitor near the refinery's north-east fence corner lowers the amount the network could detect from more than 20 metric tons a year to about {mon_dl_lo} to {mon_dl_hi}.",
      " It would still not tell reliably which of the two facilities releases more, because that answer changes with what is assumed about where inside the refinery the gas escapes. The best location also depends somewhat on that assumption."),
    p("An earlier version of this page gave an estimate of about 7 metric tons a year from community monitor CM2. That estimate relied on CM2's wind readings. After the CM2 wind sensor was moved on February 4, 2025, its recorded directions differed from nearby stations by about 100 degrees ({cm2_diff_lo} to {cm2_diff_hi} from month to month). We have not been able to confirm the cause.",
      " When the directions are adjusted to agree with nearby stations, no signal from the refinery's direction remains, and we have withdrawn the figure."),
    p("For comparison, Suncor reported approximately 2.3 metric tons of hydrogen sulfide to Colorado for 2024 (2.6 in EPA's Toxics Release Inventory for 2023). The available measurements cannot establish whether",
      " that figure is too low, too high or about right."),
    note("We also compared hydrogen sulfide at CM2 with CM8 during reported sulfur-related incidents, against other hours of the same months. We found no statistically detectable increase during",
      " reported incidents (all sulfur-related events: +0.10 ppb, interval -0.23 to 0.45; flare events only: +0.20 ppb, interval -0.17 to 0.61), and no reliable link between flare hydrogen sulfide and readings at CM2.",
      " This analysis may miss short-lived releases, emissions carried away from the monitors and events involving pollutants other than hydrogen sulfide.")),
  step(7, "Inventories",
    p("What Suncor reports to the state and EPA, against the estimates on this site (metric t/yr)."),
    tableOutput("su_inv"),
    h6("Which refinery processes account for reported emissions?"),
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
  step(9, "Flares, stacks and sulfur dioxide: what satellites and monitors can tell us",
    p(tags$em("This part comes from a second study that is still a working draft. Its simulation results are exploratory and have not been independently reviewed.")),
    h5("What we observed"),
    tags$ul(
      tags$li(span(class = "badge bg-success", "Observed measurements"), tags$b(" Heat at the flares, seen from space. "),
        "Daytime Sentinel-2 and Landsat images often show a thermal anomaly (a hot spot) at the mapped flare locations.",
        " Each image is one late-morning pass. An image cannot show why a flare was hot or how much was emitted,",
        " and the images give only moderate confidence about which flare it was."),
      tags$li(span(class = "badge bg-success", "Observed measurements"), tags$b(" Images without a matching public record. "),
        "For some of those images we found no matching entry in the public notices and reports we compiled. Counts are being checked by a second reader for a separate study and are not given here.",
        " We do not know how complete those records are or what size of flaring must be reported. An image without a matching record does not mean that a notice was required or that flaring went unreported."),
      tags$li(span(class = "badge bg-success", "Observed measurements"), tags$b(" Sulfur dioxide during upsets. "),
        "During three documented upsets (April 2023, twice, and May 2026), EPA monitors downwind of the refinery read higher than the others,",
        " by {so2_ev_a}, {so2_ev_b} and {so2_ev_c} parts per billion on average. None of the three remains statistically firm once we account for having tested several events.")),
    h5("Can monitors tell a flare from a stack?"),
    p(span(class = "badge bg-primary", "Research model estimates"), " Not with the monitors that exist today. One stack, the Plant 1 tail gas incinerator (H-25), reports its sulfur dioxide every hour,",
      " which gave us a rare check. It released {h25_measured} metric tons a year by its own measurement. Working backwards from the air monitors, the same method returned",
      " between zero and minus {h25_est_lo}, depending on the wind error assumed: never close to the measured amount, and below zero is impossible. Six dispersion models, including EPA's AERMOD, all predicted poorly where that stack's emissions would be seen",
      " (rank correlation {so2_rank_lo} to {so2_rank_hi}; 1 would be perfect), and the more elaborate models did no better than the simple one."),
    p("The reason is geometry. Seen from a monitor a few kilometers away, the flares and stacks sit only a few degrees apart, while the wind direction is uncertain by tens of degrees."),
    h5("A correct refinery total can hide a wrong split"),
    p(span(class = "badge bg-secondary", "Illustrative simulation"), " In computer experiments where we set the true emissions ourselves, a standard calculation put the refinery total far too low, by half or more depending on the setup.",
      " Allowing for wind uncertainty brought the total to within about {so2_tot_avg}%. That looked like success, but it was not: the flares came out about {so2_flare_over} metric tons a year too high",
      " and the stacks about {so2_stack_under} too low, and the two errors largely cancelled. With smaller or larger simulated flares the figures were {so2_flare_over_lo} to {so2_flare_over_hi} and {so2_stack_under_lo} to {so2_stack_under_hi}, with the total 4 to 10 metric tons a year low; the pattern did not change. Checking a total against an inventory would not have caught it."),
    h5("Do satellite sightings of flaring help?"),
    p(span(class = "badge bg-secondary", "Illustrative simulation"), " Only if they are used carefully. Night satellites pass a few times a night, and in our simulations only about {sat_seen_pct}% of the hours a flare was burning",
      " fell under a clear pass. Assuming the flare was off whenever no satellite was looking made flare emissions come out about {sat_low_pct}% too low.",
      " Treating the unseen hours as unknown removed that error, though flares were still overestimated. A flare that released nothing in the simulation was still assigned {zero_flare_lo} to {zero_flare_hi} metric tons a year,",
      " so a flare estimate above zero from this network is not evidence that the flare released anything. These results depend on how we simulated satellite detection, which has not been checked against real detections at this refinery. We used simulated satellite passes, not licensed flare detections."),
    h5("What would help most"),
    p("In the simulations, measuring the wind at the height of the plumes was the only single addition that improved both the refinery total and the split between units. Adding more sulfur dioxide monitors without better wind did little."),
    quote_box(tags$b("We do not estimate how much any flare or stack released, we do not rank flares against stacks, and nothing here says whether reported emissions are accurate.")),
    p(goto("Try the activity: what can satellites see?", "Investigate"))),
  WORKING)

# ============================== Metro Water (Hite) ==============================
hite_ui <- page(
  h2("Metro Water Recovery: a major source of sulfur pollution and methane"),
  lead("Every day, the Robert W. Hite Treatment Facility processes approximately 130 million gallons of wastewater from around",
    " 2.2 million people across metropolitan Denver."),
  intro("Treating wastewater protects rivers and public health. The biological processes involved can also release hydrogen sulfide,",
    " methane and other gases into the air."),
  intro("Our measurements suggest that emissions from wastewater treatment extend beyond the sources currently represented in",
    " available facility inventories."),
  card(card_header(tags$b("In brief")), card_body(tags$ul(
    tags$li(tags$b("What happens here: "), "sewage is screened, settled, treated biologically and disinfected; the leftover solids are digested to make biogas, which is burned for power and heat."),
    tags$li(tags$b("What it can release: "), "hydrogen sulfide and other odorous sulfur gases, and methane, from open basins, incoming sewers, digesters and the gas system."),
    tags$li(tags$b("What is reported: "), "1.9 metric tons of hydrogen sulfide a year, from the energy-generating equipment only. No methane inventory. As a publicly owned",
      " treatment works it is outside EPA's Toxics Release Inventory, and its air permits do not quantify gases from the open processes."),
    tags$li(tags$b("What we measured: "), "about 21 metric tons of hydrogen sulfide a year and hundreds of kilograms of methane an hour."),
    tags$li(tags$b("What remains uncertain: "), "the exact amounts, which processes they come from, and how much reaches neighborhoods on still nights."),
    tags$li(tags$b("What would help: "), "nighttime monitoring, a methane and hydrogen sulfide inventory for the whole plant, and measurements before and after the switch to renewable natural gas.")))),
  layout_column_wrap(width = 1/2,
    card(full_screen = TRUE, card_header("Process areas (OpenStreetMap)"), plotlyOutput("hi_map", height = "520px"),
      takeaway("the open treatment basins (blue) and the digesters and tanks (brown).",
        "the plant covers about 66 hectares in two areas, with dozens of open basins and tanks.",
        "which processes release the most hydrogen sulfide and methane."),
      note("Blue: treatment basins. Brown: digesters and tanks. Red points: the centers of the plant's main (52 ha) and north (14 ha) areas used",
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
        " site is about ", round(HITE_H2S/1.93), " times that, because the open processes are not inventoried. The difference reflects, at least in part, which processes existing inventories include: the reported figure covers energy-generating equipment, while our measurements also capture releases from wastewater treatment and handling. The comparison does not establish that the facility has failed to meet its reporting obligations.")),
    note("A follow-up study is planned to measure Hite's methane before and after RNG start-up."))),
  card(card_header("What we estimate for Hite"), tableOutput("hi_tab")),
  WORKING)

# ============================== Phillips 66 ==============================
p66_ui <- page(
  h2("Phillips 66: tracing emissions from fuel storage and distribution"),
  lead("The Phillips 66 Denver Terminal receives, stores and distributes fuel. Gasoline and other petroleum products arrive by",
    " pipeline, are stored in large tanks and are transferred into tanker trucks."),
  intro("Fuel vapors can escape during storage and loading. Because the terminal is close to Suncor and other petroleum facilities,",
    " identifying the origin of these vapors requires measurements from several locations and careful analysis of wind direction."),
  intro("Our results suggest that some benzene detected along the terminal's northern boundary originates within the facility. The",
    " exact equipment responsible remains uncertain."),
  card(card_header(tags$b("In brief")), card_body(tags$ul(
    tags$li(tags$b("What happens here: "), "gasoline, ethanol, jet fuel and diesel are stored in tanks and loaded into trucks at a loading rack whose vapors are burned in a vapor combustion unit.",
      " It is a terminal, not a refinery, at 3960 E 56th Ave, south of Suncor with the NuStar (now Sunoco) terminal in between."),
    tags$li(tags$b("What it can release: "), "benzene and other fuel vapors."),
    tags$li(tags$b("What is reported: "), "0.25 metric tons of benzene a year. It reports no hydrogen sulfide or methane."),
    tags$li(tags$b("What we measured: "), "benzene detected most often on the north fence, and more often when the wind blows from inside the terminal."),
    tags$li(tags$b("What remains uncertain: "), "whether the loading rack or the tanks are responsible, and whether the August 2025 rise reflects more benzene or a change in how the analyzer software calculates concentrations."),
    tags$li(tags$b("What would help: "), "fence instruments able to measure lower concentrations, and the two-week benzene samplers that refineries must use but terminals need not.")))),
  layout_sidebar(sidebar = sidebar(width = 280,
      checkboxGroupInput("pp_layers", "Show", c("Fence paths (benzene detection)" = "paths", "Tanks" = "tanks", "Loading rack and vapor combustion unit" = "rack",
        "NuStar terminal" = "nustar", "Suncor fence and south tank farm" = "suncor", "Source-location scan" = "scan"),
        c("paths", "tanks", "rack", "nustar", "suncor")),
      radioButtons("pp_wind", "Wind for the scan", c("CM8" = "CM8", "CM10" = "CM10", "CM6" = "CM6"), "CM8", inline = TRUE),
      note("The scan shows how much better a benzene source placed in each cell of about 60 m explains the fence detections than",
        " background alone (log-likelihood gain).")),
    card(full_screen = TRUE, plotlyOutput("pp_map", height = "600px"),
      takeaway("which fence paths detect benzene most often, and where they sit relative to the loading rack, the tanks and the neighbors.",
        "the north fence detects benzene in 5-14% of values and the south fence in under 1%.",
        "whether the loading rack or the tanks are responsible."))),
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
      tags$li(tags$b("A step change in August 2025."), tags$b(" What we found: "), "beginning in August 2025, the terminal's fenceline monitors recorded benzene above 2 ppb several times more often than in the same months of 2024.",
        " On the north-east path (path 6), readings of 5 ppb or more went from 1.5% of values in August to December 2024 to 9.0% in August to December 2025, and readings of 2 ppb or more from 2.8% to 12.4%.",
        " Four other paths rose from near zero to about 1 to 2% at 2 ppb or more; the south path stayed near zero.",
        tags$b(" Is the monitor simply more sensitive? "), "That does not explain it. We counted only readings well above the detection limit, and typical detection limits were similar in the two periods (path 6: 0.55 ppb in late 2024, 0.42 ppb in late 2025).",
        " Phillips 66's quarterly reports do show a monitoring fault in mid-2025: about 90% of path 6 benzene data for June was invalid and July's detection limit was unusually high (7.4 ppb, against about 1 ppb in the spring), after which the operator updated the analyzer software and computer.",
        tags$b(" What remains uncertain: "), "in the same summer (permit issued August 1, 2025) the state allowed gasoline tank T201 to be converted from a fixed roof to an internal floating roof",
        " and taken off the vapor combustion unit, saying the change would not increase emissions. We have not established when those changes were carried out, and a floating roof is itself an emission control.",
        " We cannot yet tell whether benzene levels rose or the updated software began calculating concentrations differently. The instrument's raw spectra are kept for five years, and reprocessing them on a consistent basis could settle this."),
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
        "The T201 change was approved as a minor permit modification, which has no public notice or comment period. The Center for Biological Diversity petitioned EPA to object in September 2025; EPA denied the petition on May 19, 2026 (Order VIII-2025-34). EPA's order addresses the permitting procedure, not the terminal's emissions.",
        "No fenceline notification threshold (benzene 18 ppm, H2S 0.36 ppm, 1-h) has been exceeded.")))),
  WORKING)

# ============================== Alerts ==============================
alerts_ui <- page(
  h2("Do industrial notifications coincide with elevated air pollution?"),
  lead("Residents may receive notifications when industrial facilities conduct maintenance, experience equipment problems or",
    " increase flaring. But what do these notifications tell us about the air people are breathing?"),
  card(class = "border-primary", card_header(tags$b("What we learned")), card_body(
    p("Suncor's operational notifications provide information about refinery activities, including flaring, maintenance and equipment shutdowns."),
    p("Most elevated hydrogen sulfide measurements occurred outside the 48 hours following a notification. The overlap between notifications and",
      " elevated concentrations was approximately what we would expect by chance."),
    p("Residents may therefore experience elevated pollution without receiving an industrial notification. A separate community air-quality",
      " notification system could help address this gap."),
    note("This analysis tests whether notifications coincide with pollution. Whether they help residents would also depend on who receives them, how they are understood and what people do."))),
  card(card_header("Four kinds of information, four different questions"), card_body(
    stat_table(c("Information residents receive", "Question it answers"), list(
      c("Industrial notification", "What is happening at a facility?"), c("Fenceline monitoring", "What is being measured at its boundary?"),
      c("Community monitoring", "What is being measured in the neighborhood?"), c("Health advisory", "What precautions, if any, are recommended?"))))),
  card(card_header("Three different kinds of notifications"), card_body(
    tableOutput("al_kinds"),
    tags$ul(
      tags$li(tags$b("Operational notifications."), " Suncor sends text and email notifications (through Everbridge) before or during flaring, smoke,",
        " odors, start-ups, shutdowns and maintenance. They describe operations, not measured concentrations. We have 19 of them from June 2025 to December 2026."),
      tags$li(tags$b("Fenceline notifications (Colorado HB21-1189)."), " Both facilities run fence analyzers and must notify the",
        " public when a 1-hour average crosses a set threshold. At Phillips 66 the thresholds are 18 ppm for benzene, 0.36 ppm for hydrogen sulfide and",
        " 1.3 ppm for hydrogen cyanide. We have not confirmed the values in Suncor's plan."),
      tags$li(tags$b("Monthly incident reports."), " Suncor publishes these after the fact. They describe each reportable event and state that community",
        " monitors showed nothing above acute health guidelines.")))),
  card(card_header("How the fenceline notification thresholds compare with health benchmarks"), tableOutput("al_thr"),
    note("ppm values converted to ppb (1 ppm = 1,000 ppb). Highest measured values: Phillips 66 fence paths, 5-minute path averages (2024-2026); community",
      " monitors, hourly averages from reference-grade analyzers (2025). The thresholds are set to flag emergencies, a different purpose from health screening.")),
  card(card_header("Fenceline notification history"), card_body(
    p("Phillips 66's notifications page lists no fenceline notification, and each of its quarterly reports states that no threshold was exceeded."))),
  card(card_header("Do alerts coincide with elevated community pollution?"), card_body(
    p("We compared Suncor's operational notifications with hydrogen sulfide measurements from nearby community monitors. Most hours with",
      " elevated H2S occurred outside the 48 hours following a notification, and the share that did follow one is about what chance alone would give.",
      " Many occurred on calm nights, when pollution can accumulate from multiple sources."),
    p(tags$b("Consequently, residents may experience elevated H2S without receiving an industrial notification.")),
    tableOutput("al_site"),
    p("H2S in the 48 hours after each alert, and how that compares with any other 48 hours at the same monitor (percentile 50 = typical):"),
    tableOutput("al_each")),
    note("CM2 and CM8 (2025) and CDPHE's Birch Street analyzer (October 2025 to June 2026), hourly means. Much of the H2S at these monitors is attributed to the wastewater plant, and the highest",
      " values occur on calm nights, so this does not test whether flaring raises other pollutants. At Suncor's own fence, butane was about 12% higher during the 2026 alert windows,",
      " an estimate whose uncertainty includes no increase, with no corresponding increase in benzene or H2S (see the ", goto("Suncor page", "Suncor"), ").")),
  card(card_header("What this means"), card_body(
    p("Operational notifications and air-quality warnings do different jobs. The existing notifications tell residents about visible or",
      " planned operations, as they are designed to. They are not designed to report the air people are breathing, and our comparison",
      " shows the gap between the two."),
    p(tags$b("What information would be useful to residents?"), " A community air-quality notification could provide:"),
    tags$ul(tags$li("The pollutant detected."), tags$li("Where and when it was measured."), tags$li("How high concentrations were."),
      tags$li("How long elevated concentrations persisted."), tags$li("Relevant public health guidance."), tags$li("Whether the source has been identified.")),
    note("This is our reading of the data, not a regulatory finding."))),
  p(goto("Violations and enforcement at the three facilities", "Violations")),
  p(goto("Timeline of permits, violations and reported events, with the documents", "Timeline")),
  WORKING)

# ============================== Violations ==============================
violations_ui <- page(
  h3("Violations and enforcement at the three facilities"),
  p(goto(tags$b("See these on a timeline, with links to the documents"), "Timeline")),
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

# ============================== Timeline ==============================
TL <- ld("timeline.rds")
TL_CAT <- c("Permit", "Notice", "Enforcement", "Petition", "Report", "Inspection", "Reported event", "Community notification")
TL_COL <- c(Permit = "#2166ac", Notice = "#e08214", Enforcement = "#b2182b", Petition = "#7b3294", Report = "#1b7837", Inspection = "#666666", `Reported event` = "#f4a582", `Community notification` = "#92c5de")
TL_FAC <- c("Suncor refinery", "Phillips 66 Denver terminal", "Metro Water Recovery (Hite)")
timeline_ui <- page(
  h3("Timeline of permits, violations and reported events"),
  intro("Each dot is a dated public record for one of the three facilities: a permit, a notice of violation, an enforcement action, a petition, an inspection,",
    " or an event the refinery itself reported. Click a dot, or a row in the table, to read what it is and open the official document."),
  layout_columns(col_widths = c(4, 4, 4),
    checkboxGroupInput("tl_fac", "Facilities", TL_FAC, TL_FAC),
    checkboxGroupInput("tl_cat", "Kinds of record", TL_CAT, setdiff(TL_CAT, "Community notification")),
    sliderInput("tl_yr", "Years", 2011, 2026, c(2019, 2026), step = 1, sep = "")),
  plotlyOutput("tl_plot", height = "430px"),
  uiOutput("tl_detail"),
  card(card_header("All records shown above"), DTOutput("tl_table")),
  takeaway("each row of dots is one facility; colors show the kind of record. Notices and enforcement actions are in orange and red.",
    "the refinery has a notice or enforcement action in most years, and reports many events itself each year.",
    "a notice of violation or compliance advisory states an agency's allegations. It is not a final finding."),
  note("Sources: the Colorado Department of Public Health and Environment (orders, advisories and permits), the U.S. Environmental Protection Agency (notices, orders and the ECHO compliance database, which covers about the last five years),",
    " and Suncor's own monthly summaries of reportable events (from February 2023) and community notifications (from June 2025). Links open the official copy. Where an agency does not post a document at its own address,",
    " the link opens the agency page that lists it. Phillips 66 and Metro Water Recovery do not publish event summaries like Suncor's, so their rows hold fewer records; that does not by itself mean fewer events occurred.",
    " Reported events are placed on the day they began."),
  p(goto("Violations and enforcement: where each facility stands", "Violations")),
  WORKING)

# ============================== Health benchmarks ==============================
health_ui <- page(
  h2("What do these measurements mean for health?"),
  h4(class = "text-muted", "Understanding health benchmarks"),
  lead("Health agencies develop concentration benchmarks to help evaluate potential health concerns. Some apply to brief exposures",
    " lasting an hour, while others address exposure over months or years."),
  intro("A concentration above a benchmark warrants closer attention. It does not establish that an individual experienced a health",
    " effect. The meaning of a measurement depends on the pollutant, its concentration and how long people are exposed."),
  h4("What did we find?"),
  layout_column_wrap(width = 1/3,
    card(card_header(tags$b("Hydrogen sulfide")), card_body(
      p("At the community monitor nearest the wastewater treatment plant (CM8), hydrogen sulfide exceeded California's one-hour health benchmark",
        " (30 parts per billion, set to protect against headache and nausea) during {cm8_rel_hours} of {cm8_t101_hours} monitored hours in 2025, approximately 1% of the available observations.",
        " Elevated concentrations occurred particularly during calm nights. Because this monitor's reference-grade data begin on April 2, these observations cannot",
        " establish how often elevated concentrations occurred across the entire year."),
      p("Three other monitors with reference-grade analyzers exceeded it in 10 to 27 hours (CM6 27, CM2 12, CM10 10).",
        " Monitors that kept their original low-cost sensors also recorded exceedances (1 to 31 hours); those readings are less certain."),
      p(tags$b("Long-term average. "), "At the two reference-grade monitors with a nearly complete year (CM1 and CM2), the 2025 average was about equal to",
        " EPA's long-term reference concentration of 1.44 parts per billion (1.04 and 1.01 times). At CM7 it was about a third. Monitors with",
        " partial years ranged up to about twice the reference concentration (CM8, April to December)."),
      p(tags$b("Odor. "), "The smell is noticeable at far lower levels. Using rolling 30-minute averages, which match the World Health Organization odor",
        " guideline (5 parts per billion), 14% of periods at CM8 were above it, and 1 to 10% at the other reference-grade monitors.",
        " Repeated odor episodes are themselves linked to headaches, nausea and poorer sleep."))),
    card(card_header(tags$b("Benzene")), card_body(
      p("We are not showing community-monitor benzene against health benchmarks at present. The benzene baseline at several monitors shifts in steps between months,",
        " which looks like an instrument effect, and we are waiting for an explanation. Benzene measured at the facility boundaries is on the ", goto("benzene page", "Benzene"), "."))),
    card(card_header(tags$b("Methane")), card_body(
      p("At the concentrations observed in this study, methane is primarily a concern because of its contribution to climate change. It has no",
        " health benchmark at outdoor levels.")))),
  card(card_header("What these measurements cannot tell us"), card_body(
    p("Outdoor monitors cannot determine how much pollution an individual person breathes. Personal exposure depends on where people spend",
      " their time, conditions inside buildings and other sources of pollution. This page is a screening comparison, not a health risk assessment."))),
  h4("Each monitor against each benchmark"),
  intro("We compare each benchmark with the matching average: hourly values with 1-hour benchmarks, daily averages with 1 to 14-day values,",
    " monthly averages with intermediate values and annual averages with long-term values. Different agencies set different values, and several",
    " hydrogen sulfide values are based on odor, not health."),
  layout_column_wrap(width = 1/2,
    card(card_header("How to read the chart"), card_body(tableOutput("hb_guide"),
      note("Each cell is the measured concentration divided by the benchmark. Darker cells are higher relative to the benchmark.",
        " A value of 2 means the measured concentration was twice the selected benchmark. It does not mean that the likelihood of a health effect doubled.",
        " Benchmarks are grouped as short-term health, long-term health, and odor and nuisance, because they answer different questions.",
        " The chart and table compare the World Health Organization's 30-minute odor guideline with hourly averages. That is an approximate comparison that undercounts short peaks; the matching 30-minute figures are in the text above."))),
    card(card_header("Data completeness and instruments"), card_body(
      p("Annual averages are shown only where at least 75% of the year's hours have data. Monitors CM3, CM4, CM5 and CM9 kept their original",
        " low-cost sensors, which are less reliable at high concentrations. Where a monitor switched to a reference-grade analyzer during the year",
        " (CM8, April 2, 2025), only the hours from that analyzer are shown. Hydrogen sulfide uses hourly averages with at least 9 of 12 five-minute values.")))),
  layout_sidebar(sidebar = sidebar(width = 280,
      radioButtons("hb_sp", "Pollutant", c("Hydrogen sulfide (H2S)" = "h2s", "Toluene" = "tol"), "h2s"),
      selectInput("hb_year", "Year", as.character(2025:2022), "2025"),
      checkboxInput("hb_gain", "Correct H2S for sensor gain", TRUE),
      note("CCND published 1-h means. BTEX are measured only in 2025, at six sites. Birch Street (CDPHE reference) is included for",
        " H2S from October 2025.")),
    card(full_screen = TRUE, card_header("Benchmarks"), DTOutput("hb_bench")),
    card(full_screen = TRUE, card_header("How concentrations at each monitor compare with health benchmarks"), plotlyOutput("hb_plot", height = "640px"),
      takeaway("darker cells, and any value above 1.",
        "for hydrogen sulfide in 2025, hourly values exceeded the odor guideline at every monitor. The one-hour health benchmark was exceeded at four monitors with reference-grade analyzers (CM8, CM6, CM2, CM10) and at four with original low-cost sensors (CM3, CM4, CM5, CM9), whose readings are less certain.",
        "the original low-cost sensors are less reliable at high concentrations, and outdoor monitors do not measure what an individual breathes."),
      note("Each cell: the highest hourly, daily or monthly mean in the year (or the annual mean, for chronic benchmarks) divided",
        " by the benchmark. Cells above 1 mean the benchmark was exceeded at least once, or on average for long-term values (annual means only where at least 75% of the year's hours have data).",
        " CM3, CM4, CM5 and CM9 kept the original low-cost sensors, which are less reliable at high concentrations. H2S uses means over each clock hour, as in the paper", if (identical(SITE$h2s_hourly_src, "paper")) "" else " (the paper also applies a completeness check to data that are not public, so its counts are slightly lower: at CM8 in 2025, {cm8_rel_hours} of {cm8_t101_hours} hours above the acute level)", "; where a site switched to a T101 analyzer during the year (CM8, 2 Apr 2025) only the T101 hours are shown.")),
    card(card_header("How often each benchmark was exceeded (periods above / periods with data)"), DTOutput("hb_tab"))),
  card(card_header("Short, high peaks"), card_body(
    p(sprintf("CDPHE's night surveys recorded H2S peaks of %s ppb (8 Jun 2026) and %s ppb (24 Aug 2026) beside the plant and the Delgany interceptor. These are one-second readings, so they are not directly comparable with 1-hour benchmarks, but sustained readings above 100 ppb lasted tens of minutes on those nights.",
      f0(kv("night_mobile", "jun8_h2s_max")), f0(kv("night_mobile", "aug24_h2s_max")))),
    p("H2S's smell is noticeable to most people at a few ppb. Repeated odor episodes are themselves linked to headaches, nausea",
      " and poorer sleep and quality of life, even where toxicological benchmarks are not exceeded."))),
  bz_two_questions("hbq"),
  WORKING)

# ============================== Descriptive statistics ==============================
OA_TYPES <- c("Polar plot: mean by wind speed and direction" = "polar", "Polar plot: chance of a high value (CPF, 90th percentile)" = "cpf",
  "Time variation: hour, weekday and month" = "timevar", "Trend level: month by hour" = "trendlevel", "Calendar of daily means" = "calendar",
  "Long-term trend (Theil-Sen)" = "theilsen")
OA_SP <- c("H2S" = "h2s", "Benzene" = "benz", "Toluene" = "tol", "SO2" = "so2", "NO2" = "no2", "CO" = "co", "tVOC" = "tvoc")
descriptive_ui <- page(
  h2("How air pollution changes across locations, seasons and times of day"),
  lead("Pick a kind of plot, a pollutant and a monitor to see when and from which direction pollution arrives."),
  intro("Plots made with the openair package from the CCND community monitors' published 1-hour means",
    " (Aug 2021 - Dec 2025) and CDPHE's Birch Street analyzer (Oct 2025 - Jun 2026). Polar plots use the regional transport wind",
    " (CM8 vane, speed scaled to Birch), except Birch, which uses its own wind; a bright area shows the wind speed and direction",
    " that bring high concentrations. H2S from the original low-cost sensors is divided by 0.70 (their measured gain) so that",
    " the switch to Teledyne T101 analyzers in 2025 does not show up as a trend."),
  layout_sidebar(sidebar = sidebar(width = 300,
      selectInput("oa_type", "Plot", OA_TYPES, "polar"),
      selectInput("oa_sp", "Pollutant", OA_SP, "h2s"),
      selectInput("oa_site", "Site", c(paste0("CM", 1:10), "BIRCH"), "CM8"),
      uiOutput("oa_period_ui"),
      note("Interactive versions of several of these are under ", goto("Patterns", "Patterns"), " and ", goto("Time series", "Time series"), ".")),
    card(full_screen = TRUE, uiOutput("oa_img"),
      takeaway("in polar plots, bright areas show the wind speed and direction that bring high concentrations; in time plots, the hours and months that stand out.",
        "hydrogen sulfide is highest at night and at low wind speeds at most monitors.",
        "the record has gaps and instrument changes, and low-cost sensors can drift."))),
  card(card_header("Long-term trends at every site (Theil-Sen slope of deseasonalized monthly means, units per year)"), DTOutput("oa_trends"),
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
  h2("What are monitoring systems missing?"),
  lead("Each monitoring system reveals a different part of the picture, and each has a blind spot. This page lists what current",
    " monitoring can and cannot tell us, and what would help."),
  Q("Which facility does a plume come from?",
    "Wind direction alone often cannot tell: Hite and Suncor are about 50 degrees apart as seen from the nearest monitor, and most of",
    " the highest H2S occurs in calm, variable air at night, when no direction is meaningful. We use a network of monitors, chemistry",
    " (methane, benzene and sulfur compounds travel with different sources) and dispersion models, and leave calm-air burden unattributed.",
    goto("Plumes", "Plumes"), " \u00b7 ", goto("Sources & emissions", "Sources")),
  Q("Can short mobile measurements give an annual emission rate?",
    "Selecting the highest plume peaks from a few drives inflates the rate. Four peaks once implied ", nm("mobile_mean"), " t/yr of H2S from Hite;",
    " simulations with a known source reproduce that gap. Keeping all passes, including those with no plume, removes most of the bias.",
    goto("H2S: mobile peaks", "H2S")),
  Q("When should we monitor?",
    "Routine CDPHE drives were all between 7 am and 5 pm, but most H2S burden from Hite arrives at night. Night surveys found",
    " concentrations in the hundreds of ppb that daytime work missed.", goto("H2S: monitoring design", "H2S"), " \u00b7 ", goto("Descriptive statistics", "Descriptive")),
  Q("Are low-cost sensors good enough?",
    "Not for emission estimates: the original CCND sensors read about 70% of true plumes and their estimates swing widely with",
    " the background method. The reference-grade analyzers installed in 2025 give stable results.", goto("H2S: estimate", "H2S")),
  Q("Which dispersion model should we trust?",
    "Different dispersion models can give different emission estimates from the same measurements, and nighttime conditions are the hardest to represent.",
    " We are rerunning our comparison of two models and will report it here when it is checked.", goto("How the model works", "Model")),
  Q("Can satellites see wastewater methane?",
    paste("Only when it is concentrated.", N_SC, "satellite scenes without a plume rule out a single large point source but not several hundred kg/h"),
    " spread over the plant.", goto("Methane: satellites", "Methane")),
  Q("Do fenceline monitors identify the equipment responsible?",
    "They find persistent hotspots (Suncor's south samplers, Phillips 66's north fence) but not which tank, rack or unit.",
    " Short open paths also have high detection limits for H2S.", goto("Benzene", "Benzene"), " \u00b7 ", goto("Phillips 66", "P66")),
  Q("Do reported refinery events show up in community air?",
    "We found no statistically detectable increase in hydrogen sulfide at the nearest monitor during reported incidents. Short-lived releases,",
    " emissions carried away from the monitors and other pollutants could be missed.", goto("Suncor", "Suncor")),
  p(goto(tags$b("What should change? Our recommendations"), "Change")),
  tech("Plain-language guide to the technical terms used on this site", tableOutput("glossary")),
  p(goto("What have we learned?", "Learned")),
  WORKING)

# ============================== What should change? ==============================
change_ui <- page(
  h2("What should change?"),
  quote_box(tags$b("The effectiveness of emission controls should ultimately be evaluated by whether air quality improves where people live.")),
  lead("Our findings point to practical changes in when and where pollution is monitored, what facilities report and how residents are informed."),
  h4("Four practical questions"),
  rec_table(),
  h4("Future measurements"),
  card(card_header(tags$b("What additional monitoring would help")), card_body(tags$ul(
    tags$li("Monitoring at night, when most hydrogen sulfide reaches neighborhoods."),
    tags$li("Local wind measurements at more monitors, so that still-air episodes can be traced."),
    tags$li("Reference-grade instruments at community monitors."),
    tags$li("Measurements inside facility fences and of elevated plumes from stacks and flares."),
    tags$li("Emission inventories that cover whole facilities, including open wastewater processes, and that are split by process."),
    tags$li("More detailed industrial operating records, to compare with what the monitors see."),
    tags$li("Community notifications based on measured concentrations.")))),
  h4("Data transparency"),
  intro("Much of what we could and could not conclude depended on which records were public. Three changes would help anyone repeat or extend this work."),
  tags$ul(style = "max-width: 1000px;",
    tags$li("Publish boundary-monitor and community-monitor data at their original time resolution, in a form that can be downloaded."),
    tags$li("Report emissions by process every year, including open wastewater processes that current inventories leave out."),
    tags$li("Make permit modifications and operating records (flaring, tank and control-equipment changes) easy to find alongside the monitoring data.")),
  COMBINED,
  p(goto("What are monitoring systems missing?", "Questions"), " \u00b7 ", goto("Compare estimated, reported and permitted emissions", "Learned")),
  WORKING)

# ============================== What have we learned? ==============================
learned_ui <- page(
  h2("What have we learned?"),
  quote_box(tags$b("The highest pollution concentrations often occur when it is hardest to determine where the pollution came from.")),
  lead("Air pollution in north Denver and Commerce City comes from multiple industrial activities. Our research suggests that",
    " wastewater treatment contributes substantially to sulfur pollution and methane emissions, while petroleum refining and fuel",
    " distribution contribute to persistent benzene hotspots."),
  intro("Each monitoring system reveals a different part of this picture. Community monitors capture pollution episodes that daytime",
    " mobile surveys frequently miss. Mobile laboratories help identify where pollution is concentrated. Fence instruments reveal",
    " persistent patterns around industrial facilities. Satellites provide broader coverage but can overlook emissions distributed",
    " across a large area."),
  intro("One of our most important findings is that the highest hydrogen sulfide concentrations occur when the air is calm and",
    " pollution is hardest to trace. Improving local wind measurements, expanding nighttime monitoring and obtaining more detailed",
    " industrial operating records could help identify the sources responsible."),
  intro("Reducing pollution in industrial communities requires attention to multiple facilities and pollutants. Ultimately, the",
    " effectiveness of emission controls should be evaluated by whether air quality improves where people live."),
  COMBINED,
  h4("What we can and cannot conclude"),
  stat_table(c("Question", "What the evidence supports"), list(
    c("Does Hite release substantial hydrogen sulfide?", "Yes. Multiple analyses support this conclusion."),
    c("Does Hite release more hydrogen sulfide than the refinery?", "We cannot say. Hite is the more clearly identifiable hydrogen sulfide source. Refinery emissions remain unresolved: the model produced similar estimates where no major source is known to exist, and the network cannot see stacks and flares."),
    c("Is Hite responsible for most neighborhood odor complaints?", "We cannot determine this from the available measurements."),
    c("Does Suncor contribute to benzene pollution?", "The persistent hotspot on its southern fence supports a refinery contribution."),
    c("Can we identify the individual leaking tanks?", "No. Additional equipment-level measurements are needed."),
    c("Can air monitors tell which refinery flare or stack sulfur dioxide came from?", "Not with the existing monitors. In simulations the refinery total could look right while the split between flares and stacks was wrong."),
    c("Did flaring seen by satellite go unreported?", "We cannot say. Some days of strong flaring had no matching entry in the public records we compiled, but we do not know how complete those records are or what must be reported."),
    c("Do satellite non-detections mean Hite releases no methane?", "No. Distributed or intermittent emissions can escape detection."),
    c("Can we determine whether residents have experienced health effects?", "No. This study examines concentrations in outdoor air. Individual health outcomes require additional research."),
    c("Do the differences between our estimates and reported emissions show a violation?", "No. They largely reflect which processes inventories cover, and the methods used."),
    c("Would controlling one facility resolve community air pollution?", "No. Multiple sources contribute, and their relative importance varies by pollutant and location."))),
  p(goto(tags$b("What should change? Our recommendations"), "Change")),
  h4("Three kinds of numbers on this site"),
  tableOutput("three_kinds"),
  h4("Estimated, reported and permitted emissions, side by side"),
  intro("Metric tons per year unless stated. Estimates are ours, from measurements in the surrounding air. Reported figures are what each",
    " facility files with EPA or the state. Permitted figures are limits in air permits."),
  tableOutput("permit_tab"),
  note(tags$b("None of these comparisons shows a permit exceedance."), " The columns cover different things: our estimates for the refinery",
    " are near-ground only, reports often cover only some processes, and most permits limit individual units, not the whole facility.",
    " For Suncor and Phillips 66 the permitted column comes from the operating permits themselves: 96OPAD120 (Suncor Plants 1 and 3, July 2024),",
    " 95OPAD108 (Suncor Plant 2, May 2026) and 96OPAD160 (Phillips 66 terminal, April 2023). Permits state limits in short tons; one short ton is 0.907 metric tons.",
    " The Suncor limit of 0.54 short tons applies to a single stack, so it cannot be set against a facility-wide report or estimate.",
    " The Hite figure still comes from a state review, not the permit.",
    " For Phillips 66 we read the April 2023 permit. On August 1, 2025 the state issued a minor modification allowing gasoline tank T201 to be converted to an internal floating roof and taken off the vapor combustion unit, stating that emissions would not increase. We have read the petition against that change and EPA's order denying it, but not the modified permit or its technical review, so we cannot confirm that the limits and potential emissions shown are unchanged.",
    " Hite's estimate and its reported figure cover different processes, so the gap between them does not by itself show under-reporting.",
    " Ranges in brackets are uncertainty ranges. TRI is EPA's Toxics Release Inventory, NEI its National Emissions Inventory, GHGRP its",
    " Greenhouse Gas Reporting Program, and TAC the state's toxic air contaminant report."),
  h4("Keep exploring"),
  layout_column_wrap(width = 1/3,
    card(card_body(ul(goto("Hydrogen sulfide", "H2S"), goto("Benzene", "Benzene"), goto("Methane", "Methane")))),
    card(card_body(ul(goto("Metro Water Recovery (Hite)", "Hite"), goto("Suncor refinery", "Suncor"), goto("Phillips 66 terminal", "P66")))),
    card(card_body(ul(goto("Health", "Health"), goto("Public notifications", "Alerts"), goto("What are monitoring systems missing?", "Questions"))))),
  WORKING)

# ============================== server ==============================
site_server <- function(input, output, session) {
  # ---------- alerts ----------
  output$permit_tab <- renderTable(data.table(
    Facility = c("Hite", "Suncor and Phillips 66 area", "Phillips 66", "Suncor", "Phillips 66", "Hite", "Suncor"),
    Pollutant = c("Hydrogen sulfide", "Hydrogen sulfide", "Hydrogen sulfide", "Benzene", "Benzene", "Methane", "Methane"),
    `Our estimate` = c(sprintf("%s (statistical interval %s to %s; about %s to %s once errors in wind, plume spread and background are included)", f0(HITE_H2S, 1), nm("hite_ref_lo"), nm("hite_ref_hi"), nm("hite_wide_lo"), nm("hite_wide_hi")), paste0("Not detected. The network would need roughly ", nm("sun_det"), " metric tons a year to detect the refinery reliably"), "No estimate",
      "0.60 (0.32 to 0.92), near-ground only", "No estimate", "171 and 435 kg per hour (two daytime approaches)", "No estimate"),
    Reported = c("1.93 (2024; digester-gas combustion only)", "Suncor: 2.43 (TRI 2024), 2.64 (2023), 4.10 (2022); 2.27 (TAC 2024); 2.21 (NEI 2020)", "None reported",
      "1.58 (TRI 2025); 2.17 (TRI 2024); 1.81 (TAC 2024); 2.02 (NEI 2023); 0.66 (2022; quoted in a 2026 contractor report whose source year we could not verify); 0.245 (NEI 2020)", "0.25 (TRI 2025); 0.26 (TRI 2024); 1.25 (NEI 2020)", "Nothing reported",
      "About 220 to 250 (GHGRP 2023); 308 (NEI 2020)"),
    Permitted = c("4.8 potential to emit (combustion units only; from a state review, permit not read by us)",
      "No facility-wide limit in either Suncor permit. One unit has an annual limit: the Plant 2 sulfur recovery incinerator, 0.54 short tons (0.49 metric), lowered from 10.8 in 2026. Fuel gas burned in heaters and flares is limited to 162 ppm hydrogen sulfide over 3 hours",
      "No limit: the terminal permit does not mention hydrogen sulfide",
      "No annual limit on benzene released to air. The permits set work practices, a 9 micrograms per cubic meter fence action level (annual average) and a cap of 6 metric tons a year on benzene in uncontrolled waste streams",
      "8.0 short tons (7.3 metric) for any single hazardous air pollutant, facility-wide; the state's review puts potential benzene emissions at 1.84 short tons (1.67 metric). These are from the April 2023 permit, before the August 2025 change to tank T201",
      "Nothing permitted", "No limit on methane in either Suncor permit")), width = "100%")
  output$three_kinds <- renderTable(data.table(Kind = c("Measured concentrations", "Estimated emissions", "Reported emissions"),
    `What it is` = c("How much of a pollutant an instrument recorded in the air at one place and time.",
      "How much a facility releases, worked out by us from measured concentrations, wind and a model of how air carries pollution.",
      "How much a facility tells regulators it releases, usually calculated from standard factors and not measured."),
    `How sure` = c("Most direct; limited by the instrument and where it stands.", "Approximate; changes with the model and the data used.",
      "Covers only the processes the rules require; may leave out whole parts of a facility.")), width = "100%")
  output$glossary <- renderTable(data.table(
    `Technical term` = c("Community network inversion", "Transport hours", "Stagnation", "Enhancement", "Plume encounter", "Zeros-retained estimator",
      "Known-source simulation", "Fictitious-source test", "Source footprint", "Crosswind controls", "Estimator sensitivity", "Transport structure",
      "Held-out predictive skill", "Below detection", "t/yr", "kg/h", "Open-path analyzer", "CEMS", "Cogeneration", "Fugitives", "Near-ground releases", "Fenceline", "Emission inventory", "Potential to emit",
      "Atmospheric dispersion", "Source attribution"),
    `In plain language` = c("Emissions estimated from community monitoring data", "Hours when winds allow us to trace pollution back to a source",
      "Periods with very little wind", "Increase above background concentrations", "A measurement taken while crossing a stream of polluted air",
      "Estimate using all valid measurements, including periods without elevated pollution", "A computer experiment in which the true emissions are known",
      "Testing whether the model identifies pollution sources where none exist", "The area from which pollution could reach a monitor",
      "Comparison measurements taken outside the expected plume", "How the result changes when we use a different calculation",
      "How the model represents the movement of pollution", "How well the model predicts measurements it has not previously seen",
      "Too low for the instrument to measure reliably", "Metric tons per year", "Kilograms per hour",
      "An instrument that measures pollution along a beam of light", "Continuous monitoring of emissions from industrial equipment",
      "Producing electricity and heat from captured gas", "Emissions that escape from equipment, tanks and other sources",
      "Emissions from equipment, tanks and leaks close to the ground", "The boundary of an industrial facility", "An accounting of how much pollution a facility releases",
      "How much a facility could release under specified operating conditions", "How wind and turbulence spread pollution", "Identifying where pollution comes from")), width = "100%")
  output$hb_guide <- renderTable(data.table(Value = c("0.5", "1.0", "2.0", "5.0"),
    Meaning = c("Half the benchmark", "Equal to the benchmark", "Twice the benchmark", "Five times the benchmark")), width = "100%")
  output$al_kinds <- renderTable(data.table(Notification = c("Operational notification", "Fenceline notification", "Monthly incident report"),
    `What does it tell you?` = c("A facility is undertaking an activity or experiencing an incident.",
      "A monitor at the facility boundary has recorded concentrations above a specified notification threshold.",
      "A facility has documented an earlier event or regulatory deviation.")), width = "100%")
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
  # ---- Timeline ----
  tl_dat <- reactive({ req(TL); d <- TL[facility %in% input$tl_fac & category %in% input$tl_cat & as.integer(format(date, "%Y")) >= input$tl_yr[1] & as.integer(format(date, "%Y")) <= input$tl_yr[2]]
    d[, lane := match(facility, TL_FAC) + (match(category, TL_CAT) - 4.5) * 0.09]; d })
  tl_sel <- reactiveVal(NULL)
  output$tl_plot <- renderPlotly({ d <- tl_dat(); validate(need(nrow(d) > 0, "No records match these choices."))
    p <- plot_ly(source = "tl")
    for (k in intersect(TL_CAT, unique(d$category))) { x <- d[category == k]
      p <- add_trace(p, data = x, x = ~date, y = ~lane, type = "scatter", mode = "markers", name = k, customdata = ~id,
        marker = list(color = TL_COL[[k]], size = if (k %in% c("Reported event", "Community notification", "Inspection")) 7 else 12, line = list(color = "white", width = 1)),
        text = ~sprintf("%s<br>%s", format(date, "%B %d, %Y"), title), hoverinfo = "text") }
    p <- layout(p, xaxis = list(title = ""), yaxis = list(title = "", tickvals = seq_along(TL_FAC), ticktext = c("Suncor", "Phillips 66", "Metro Water<br>(Hite)"), range = c(3.6, 0.4), zeroline = FALSE),
      legend = list(orientation = "h", y = -0.15), margin = list(t = 10))
    event_register(p, "plotly_click") })
  observeEvent(event_data("plotly_click", source = "tl"), { e <- event_data("plotly_click", source = "tl"); if (!is.null(e$customdata)) tl_sel(as.integer(e$customdata[[1]])) })
  observeEvent(input$tl_table_rows_selected, { i <- input$tl_table_rows_selected; d <- tl_dat()[order(-as.numeric(date))]; if (length(i)) tl_sel(d$id[i]) })
  output$tl_detail <- renderUI({ i <- tl_sel()
    if (is.null(i)) return(div(class = "alert alert-light", "Click a dot or a table row to see the record and its document."))
    r <- TL[id == i]; req(nrow(r) == 1)
    card(class = "border-primary", card_body(
      p(class = "mb-1", span(class = "badge", style = sprintf("background:%s;", TL_COL[[r$category]]), r$category), " ", tags$b(format(r$date, "%B %d, %Y")), " \u00b7 ", r$facility),
      h5(r$title), p(r$what),
      p(class = "mb-0", tags$a(href = r$url, target = "_blank", rel = "noopener", class = "btn btn-primary btn-sm", "Open the document"), span(class = "small text-muted ms-2", paste("Source:", r$source))))) })
  output$tl_table <- renderDT({ d <- tl_dat()[order(-as.numeric(date))]
    datatable(d[, .(Date = format(date), Facility = facility, Kind = category, Record = title,
      Document = sprintf("<a href=\"%s\" target=\"_blank\" rel=\"noopener\">Open</a>", url))], escape = c(1, 2, 3, 4), rownames = FALSE, selection = "single",
      options = list(pageLength = 10, dom = "ftp")) })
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
  observeEvent(input$goto, nav_select("main", input$goto))
  S <- SITE
  # ---------- overview ----------
  output$h2s_fac <- renderTable(data.table(Source = c("Hite wastewater treatment facility", "Refinery, fuel terminals, sewers and other possible sources"),
    `Estimated annual H2S emissions (2025)` = c(sprintf("Approximately %s metric tons (about %s to %s once errors in wind, plume spread and background are included)", f0(HITE_H2S), nm("hite_wide_lo"), nm("hite_wide_hi")), "Not detected or not estimated (see below)"),
    `Reported to regulators` = c("1.9 metric tons (energy-generating equipment only)", "2.3 to 2.6 metric tons (Suncor); none reported by Phillips 66")), width = "100%")
  output$ov_frame <- renderTable(data.table(Pollutant = c("Hydrogen sulfide", "Benzene", "Methane"),
    `Main discovery` = c("The largest concentration episodes occur under conditions that make the source difficult to identify.",
      "A persistent hotspot is visible at the refinery boundary, but individual emission sources remain unresolved.",
      "Ground measurements indicate substantial emissions despite repeated satellite non-detections."),
    `Broader implication` = c("Monitoring designed to estimate emissions may miss the worst exposure episodes.",
      "Fence monitoring for compliance cannot substitute for assessing what communities are exposed to.",
      "Satellites can miss emissions distributed across a large facility.")), striped = TRUE, width = "100%")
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
        shapes = list(list(type = "line", x0 = as.Date("2025-08-01"), x1 = as.Date("2025-08-01"), y0 = 0, y1 = 1, yref = "paper", line = list(dash = "dash", color = "gray"))))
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
    x <- rbind(x, data.table(Pollutant = c("Benzene", "Benzene", "Hydrogen sulfide (H2S)"), Inventory = c("EPA TRI 2025", "NEI 2023", "EPA TRI 2023"), `Reported (t/yr)` = c("1.58", "2.02", "2.64")))
    tri <- S$suncor$tri_benzene   # TRI Form R air releases, pounds -> metric t
    if (!is.null(tri)) x <- rbind(x, tri[, .(Pollutant = "Benzene", Inventory = sprintf("EPA TRI %d (stack + fugitive)", reporting_year),
      `Reported (t/yr)` = sprintf("%.2f", sum(release_lb) / 2204.62)), by = reporting_year][, reporting_year := NULL])
    est <- data.table(Pollutant = c("Hydrogen sulfide (H2S)", "Benzene"), Inventory = c("This study: community network, 2025", "This study: Method 325 samplers"),
      `Reported (t/yr)` = c(paste0("Not detected (the network would need about ", nm("sun_det"), " to detect it reliably)"), f0(BZ$Q_suncor_tpy, 2)))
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
        shapes = list(list(type = "line", x0 = as.Date("2025-08-01"), x1 = as.Date("2025-08-01"), y0 = 0, y1 = 1, yref = "paper", line = list(dash = "dash", color = "gray"))))
  })
  output$pp_tri <- renderPlotly({ t <- S$p66$tri; req(t); t <- melt(t[chemical == "Benzene"], id.vars = c("chemical", "medium"), variable.name = "year", value.name = "lb")
    t[, year := as.integer(as.character(year))]
    plot_ly(t, x = ~year, y = ~lb * 0.4536 / 1000, color = ~medium, type = "bar") |> layout(barmode = "stack", yaxis = list(title = "Benzene to air, TRI (t/yr)"), xaxis = list(title = ""),
      legend = list(orientation = "h"), margin = list(t = 10))
  })
  # ---------- health ----------
  HB <- S$health
  output$hb_bench <- renderDT({ req(HB); d <- HB[pollutant == input$hb_sp]
    DT_(setnames(d[, .(Benchmark = benchmark, Agency = agency, `ug/m3` = value_ugm3, ppb = value_ppb, Averaging = averaging, `Compared with` = compare_with, Type = hb_cat(kind), Note = note)][order(Type)], "ug/m3", "\u00b5g/m\u00b3"), n = 10) })
  hb_cat <- function(k) ifelse(k == "odor", "Odor and nuisance", ifelse(k == "acute", "Short-term health", "Long-term health"))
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
      x[, `:=`(benchmark = sprintf("%s (%s, %s ppb, %s)", bj$benchmark, bj$agency, bj$value_ppb, bj$averaging), short = if (!is.null(bj$short)) bj$short else bj$benchmark, value = bj$value_ppb, unit = sub(" mean", "", bj$compare_with), ratio = worst / thr, cat = hb_cat(bj$kind))] }))
  })
  output$hb_plot <- renderPlotly({ s <- hb_stats(); req(nrow(s)); s <- s[is.finite(ratio)]
    s[, lab := sprintf("<b>%s</b><br>%s<br>%s ppb, %s", cat, short, value, unit)]
    lv <- unique(s[order(match(cat, c("Odor and nuisance", "Long-term health", "Short-term health")), value)]$lab); s[, lab := factor(lab, levels = lv)]
    s[, site := factor(site, levels = intersect(c(paste0("CM", 1:10), "BIRCH"), unique(site)))]
    plot_ly(s, x = ~site, y = ~lab, z = ~log10(pmax(ratio, 0.01)), type = "heatmap", zmin = -1.5, zmax = 1.5,
      colorscale = list(c(0, "#f7fbff"), c(0.5, "#9ecae1"), c(1, "#08306b")), text = ~ifelse(ratio >= 10, sprintf("%.0f", ratio), sprintf("%.1f", ratio)), texttemplate = "%{text}",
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
