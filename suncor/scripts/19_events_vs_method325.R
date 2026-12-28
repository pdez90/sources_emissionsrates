# Routine vs disrupted: do 2-week Method 325 benzene periods with more reported events (all units, any pollutant,
# from the quarterly excess-emission workbook 2018-2023 + sulfur table) show higher benzene, fence-wide or at the south tank farm?
suppressMessages({library(data.table); library(readxl)}); BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); set.seed(19)
X <- as.data.table(read_excel(file.path(BASE, "raw/excess_emissions/2024-05-15_suncor_excess_emissions_2018_2023.xlsx"), "Violations"))
num2date <- function(v) { v <- as.character(v); o <- suppressWarnings(as.Date(as.numeric(v), origin = "1899-12-30")); i <- is.na(o); o[i] <- suppressWarnings(as.Date(substr(v[i], 1, 10), optional = TRUE)); o }
X[, sd := as.Date(StartDate)][, ed := num2date(EndDate)][is.na(ed), ed := sd]
X <- X[is.finite(sd) & ed >= sd & ed - sd < 20 & year(sd) >= 2018]
X[, grp := fcase(grepl("Flare", `Emissions Unit`), "flare", grepl("FCC", `Emissions Unit`), "FCCU", grepl("SRU|Sulfur", `Emissions Unit`), "sulfur", default = "other")]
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
