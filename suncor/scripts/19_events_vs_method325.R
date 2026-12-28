# Routine vs disrupted: do 2-week Method 325 benzene periods with more reported events (all units, any pollutant,
# from Suncor's excess-emission reports filed with the state, 2018-2023, raw/excess_emissions/suncor_excess_emission_events_2018_2023.csv) show higher benzene, fence-wide or at the south tank farm?
suppressMessages(library(data.table)); BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); set.seed(19)
read_events <- function(f) as.data.table(readr::read_csv(f, col_types = readr::cols(.default = "c"), na = "", progress = FALSE))   # all fields as text, exactly as filed
X <- read_events(file.path(BASE, "raw/excess_emissions/suncor_excess_emission_events_2018_2023.csv"))
X[, sd := as.Date(start_date)][, ed := as.Date(end_date, format = "%Y-%m-%d")][is.na(ed), ed := sd]
X <- X[is.finite(sd) & ed >= sd & ed - sd < 20 & year(sd) >= 2018]
X[, grp := fcase(grepl("Flare", emissions_unit), "flare", grepl("FCC", emissions_unit), "FCCU", grepl("SRU|Sulfur", emissions_unit), "sulfur", default = "other")]
S <- fread(file.path(BASE, "results/method325_benzene_samples_combined.csv"))[SamplerType == "Regular Monitor" & is.finite(benz)]
S[, hi := SamplerName %in% c("FL6", "FL7", "FL8", "FL10")]
P <- S[, .(start = as.Date(start[1]), end = as.Date(end[1]), all = mean(benz), south = mean(benz[hi]), rest = mean(benz[!hi])), by = PeriodId][, diff := south - rest]
P <- P[start >= as.Date("2018-04-01") & end <= as.Date("2023-12-31")]
cnt <- function(g) sapply(seq_len(nrow(P)), function(i) X[(g == "any" | grp == g) & sd <= P$end[i] & ed >= P$start[i], .N])
for (g in c("any", "flare", "FCCU", "sulfur")) set(P, j = paste0("n_", g), value = cnt(g))
P[, mo := month(start)][, yr := year(start)]
R <- rbindlist(lapply(c("any", "flare", "FCCU", "sulfur"), function(g) rbindlist(lapply(c("all", "south", "diff"), function(y) {
  f <- as.formula(paste(y, "~ I(n_", g, " > 0) + factor(mo) + factor(yr)", sep = "")); m <- lm(f, P); co <- summary(m)$coefficients[2, ]
  data.table(events = g, benzene = y, periods_with = sum(P[[paste0("n_", g)]] > 0), periods_without = sum(P[[paste0("n_", g)]] == 0),
             effect_ugm3 = round(co[1], 3), se = round(co[2], 3), p = signif(co[4], 2)) }))))
print(R); fwrite(R, file.path(BASE, "results", "events_vs_method325.csv"))
