# Violations and enforcement actions for the three facilities, from EPA's ECHO Detailed Facility Report
# (https://echo.epa.gov). ECHO covers about the last five years of enforcement actions and three years (12 quarters)
# of compliance status, for the Clean Air Act (CAA), Clean Water Act (CWA), hazardous waste (RCRA) and related laws.
# The raw JSON for each facility is kept in site_inputs/compliance/ so the tables can be rebuilt without the network.
# ECHO throttles requests: rerun with REFRESH=1 only when an update is wanted.
#   Rscript shiny_app/prep_violations.R            (uses cached JSON where present)
#   REFRESH=1 Rscript shiny_app/prep_violations.R  (downloads again)
suppressPackageStartupMessages({ library(data.table); library(jsonlite) })
args <- commandArgs(FALSE); f <- sub("--file=", "", grep("--file=", args, value = TRUE)[1])
APP <- if (is.na(f)) normalizePath("shiny_app") else normalizePath(dirname(f)); OUT <- file.path(APP, "site_inputs", "compliance")
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
FAC <- data.table(facility = c("Suncor refinery", "Metro Water Recovery (Hite)", "Phillips 66 Denver terminal"),
                  frs = c("110032913024", "110055971998", "110000466638"))    # EPA Facility Registry Service ids
url <- function(id) paste0("https://echodata.epa.gov/echo/dfr_rest_services.get_dfr?output=JSON&p_id=", id)
get_dfr <- function(id) { p <- file.path(OUT, sprintf("echo_dfr_%s.json", id))
  if (!file.exists(p) || nzchar(Sys.getenv("REFRESH"))) { tmp <- tempfile()
    ok <- tryCatch({ download.file(url(id), tmp, quiet = TRUE, mode = "wb"); TRUE }, error = function(e) FALSE)
    if (ok && is.null(fromJSON(tmp, simplifyVector = FALSE)$Results$Error)) file.copy(tmp, p, overwrite = TRUE) else message("ECHO did not return a report for ", id, " (throttled?); keeping any cached copy") }
  if (file.exists(p)) fromJSON(p, simplifyVector = FALSE)$Results else NULL }
nz <- function(x) if (is.null(x)) NA_character_ else as.character(x)
money <- function(x) { v <- suppressWarnings(as.numeric(gsub("[$,]", "", nz(x)))); if (is.na(v)) 0 else v }
# plain-language meaning of the law sections ECHO lists
LAW <- c("112[R][7]" = "Chemical accident prevention (risk management program)", "103A" = "Failure to report a hazardous release promptly",
         "304" = "Emergency release notification", "312" = "Hazardous chemical inventory reporting", "OTHER" = "Air permit and emission-limit violations (state order)")
status <- notices <- actions <- hpv <- list()
for (i in seq_len(nrow(FAC))) { d <- get_dfr(FAC$frs[i]); fac <- FAC$facility[i]; if (is.null(d)) next
  for (s in d$EnforcementComplianceSummaries$Summaries) status[[length(status) + 1]] <- data.table(facility = fac, law = nz(s$Statute),
    current_status = nz(s$CurrentStatus), quarters_in_noncompliance = nz(s$QtrsInNC), quarters_in_significant_noncompliance = nz(s$QtrsInSNC),
    inspections_5yr = nz(s$Inspections), last_inspection = nz(s$LastInspection), informal_actions_5yr = nz(s$InformalActions), formal_actions_5yr = nz(s$FormalActions),
    penalties = money(s$TotalPenalties) + money(s$TotalCasePenalties))
  for (n in d$Notices$Notice) notices[[length(notices) + 1]] <- data.table(facility = fac, date = nz(n$NoticeDate), law = nz(n$Statute),
    type = nz(n$ActionType), agency = nz(n$LeadAgency), permit_id = nz(n$SourceID), id = nz(n$EnfIdentifier))
  for (a in d$CaseFormalActions$Action) { st <- a$Settlements$Settlement
    actions[[length(actions) + 1]] <- data.table(facility = fac, date = nz(a$IssueDate), law = nz(a$StatuteCode), section = nz(a$LawSectionCode),
      what = unname(LAW[nz(a$LawSectionCode)]), agency = nz(a$LeadAgency), type = nz(a$CaseType), case_id = nz(a$CaseID),
      penalty = sum(vapply(st, function(x) money(x$FederalPenalty) + money(x$StateLocalPenalty), 0)),
      supplemental_project = sum(vapply(st, function(x) money(x$SepCost), 0))) }
  for (src in d$AirCompliance$Sources) for (h in src$HPVProgramsPollutants) hpv[[length(hpv) + 1]] <- data.table(facility = fac, permit_id = nz(h$SourceID),
    kind = nz(h$ERPType), first_listed = nz(h$Qtr1Status), programs = nz(h$AirPrograms), pollutants = nz(h$AirPollutants), agency = nz(h$Agency))
}
wr <- function(x, f) { x <- rbindlist(x, fill = TRUE); fwrite(x, file.path(OUT, f)); cat(sprintf("%-28s %d rows\n", f, nrow(x))) }
wr(status, "compliance_status.csv"); wr(notices, "compliance_notices.csv"); wr(actions, "compliance_actions.csv"); wr(hpv, "compliance_hpv.csv")
writeLines(c(format(Sys.Date()), paste(FAC$facility, FAC$frs, sep = ": FRS ")), file.path(OUT, "retrieved.txt"))
