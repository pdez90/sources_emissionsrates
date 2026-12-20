# Timeline of permits, notices, enforcement and reported events at the three facilities, for the "Timeline" page.
# Inputs (all public records):
#   site_inputs/timeline/timeline_documents.csv        hand-compiled list of dated documents with their official links
#   site_inputs/compliance/compliance_*.csv            EPA ECHO notices, formal actions and inspections (prep_violations.R)
#   site_inputs/timeline/suncor_reportable_events_2023_2026.csv   events from Suncor's monthly reportable-event summaries
#   site_inputs/timeline/suncor_notifications_2025_2026.csv       Suncor community notifications
# Output: public_data/timeline.rds.   Run: Rscript shiny_app/prep_timeline.R, then Rscript update_manifest_files.R in shiny_app.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(FALSE); f <- sub("--file=", "", grep("--file=", args, value = TRUE)[1])
APP <- if (is.na(f)) normalizePath("shiny_app") else normalizePath(dirname(f)); IN <- file.path(APP, "site_inputs")
ECHO <- c("Suncor refinery" = "110032913024", "Metro Water Recovery (Hite)" = "110055971998", "Phillips 66 Denver terminal" = "110000466638")
echo_url <- function(fac) paste0("https://echo.epa.gov/detailed-facility-report?fid=", ECHO[fac])
SUNCOR_EVENTS <- "https://www.suncor.com/en-ca/what-we-do/refining/commerce-city-refinery/safety-and-environment-information#reportable-event-summaries"
LAWS <- c(CAA = "Clean Air Act", CWA = "Clean Water Act", RCRA = "hazardous waste law", EPCRA = "emergency reporting law", CERCLA = "hazardous release reporting law")
law <- function(x) ifelse(x %in% names(LAWS), LAWS[x], x)

doc <- fread(file.path(IN, "timeline", "timeline_documents.csv"))[, date := as.Date(date)]

n <- fread(file.path(IN, "compliance", "compliance_notices.csv"))[, date := as.Date(date, "%m/%d/%Y")]
n <- n[, .(facility, date, category = "Notice", title = sprintf("%s (%s)", ifelse(grepl("Letter", type), "Letter of violation or warning letter", ifelse(type == "COMPLIANCE ADVISORY", "Compliance advisory", type)), law(law)),
  what = sprintf("Issued by %s under the %s. A notice states an agency's allegations; it is not a final finding.", ifelse(agency == "State", "the state", agency), law(law)), url = echo_url(facility), source = "EPA ECHO")]
a <- fread(file.path(IN, "compliance", "compliance_actions.csv"))[, date := as.Date(date, "%m/%d/%Y")]
a <- a[, .(penalty = sum(penalty), sep = sum(supplemental_project), what = paste(unique(what), collapse = "; ")), by = .(facility, date, law, agency)]
a <- a[, .(facility, date, category = "Enforcement", title = sprintf("Formal enforcement action (%s)", law(law)),
  what = sprintf("%s. Lead agency: %s.%s%s", what, ifelse(agency == "State", "the state", agency), ifelse(penalty > 0, sprintf(" Penalty $%s.", format(penalty, big.mark = ",")), ""),
    ifelse(sep > 0, sprintf(" Community project $%s.", format(sep, big.mark = ",")), "")), url = echo_url(facility), source = "EPA ECHO")]
s <- fread(file.path(IN, "compliance", "compliance_status.csv"))[nzchar(last_inspection)]
s <- s[, .(facility, date = as.Date(last_inspection, "%m/%d/%Y"), category = "Inspection", title = sprintf("Most recent inspection (%s)", law(law)),
  what = sprintf("Most recent inspection listed by EPA under the %s. Current status: %s.", law(law), tolower(current_status)), url = echo_url(facility), source = "EPA ECHO")]
echo <- rbind(n, a, s)
# drop ECHO air rows that repeat a document already listed with its own link (same facility and day)
echo <- echo[!(paste(facility, date) %in% paste(doc$facility, doc$date) & grepl("Clean Air Act", title))]

ev <- fread(file.path(IN, "timeline", "suncor_reportable_events_2023_2026.csv"), encoding = "UTF-8")
for (k in c("title", "unit", "summary")) set(ev, j = k, value = gsub("\u2082", "2", gsub("\u2013|\u2014", "-", gsub("\u2018|\u2019", "'", ev[[k]]))))
first_date <- function(x) { m <- regmatches(x, regexpr("[A-Z][a-z]+ [0-9]{1,2}", x)); y <- regmatches(x, regexpr("20[0-9]{2}", x)); as.Date(paste(m, y), "%B %d %Y") }
ev[, date := as.Date(vapply(event_date, function(x) { d <- tryCatch(first_date(x), error = function(e) NA); if (length(d) != 1) NA_real_ else as.numeric(d) }, 0), origin = "1970-01-01")]
ev[, media := fifelse(grepl("air", media, ignore.case = TRUE), "air", fifelse(grepl("water", media, ignore.case = TRUE), "water", fifelse(grepl("soil|land", media, ignore.case = TRUE), "soil", "other")))]
ev <- ev[!is.na(date), .(facility = "Suncor refinery", date, category = "Reported event", title = gsub("[^ -~]", "-", title),
  what = sprintf("Reported by Suncor (%s; %s). %s", media, gsub("[^ -~]", "-", unit), gsub("[^ -~]", "-", summary)), url = SUNCOR_EVENTS, source = "Suncor monthly summary")]
nt <- fread(file.path(IN, "timeline", "suncor_notifications_2025_2026.csv"))
nt <- nt[, .(facility = "Suncor refinery", date = as.Date(substr(posted_local, 1, 10)), category = "Community notification", title = paste0("Notification: ", type),
  what = gsub("[^ -~]", "-", summary), url = SUNCOR_EVENTS, source = "Suncor notification")]

tl <- rbind(doc, echo, ev, nt, fill = TRUE)[!is.na(date)][order(date)]; tl[, id := .I]
saveRDS(tl, file.path(APP, "public_data", "timeline.rds"), version = 2)
print(tl[, .N, keyby = .(facility, category)]); cat("date range", format(range(tl$date)), "\n")
