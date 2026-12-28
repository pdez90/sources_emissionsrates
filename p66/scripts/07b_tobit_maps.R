# Four-panel map of the Tobit held-out gain over background per candidate cell (wind CM8, CM10, CM6, CM6+15) on one shared
# colour scale, with circles for cells whose bootstrap win frequency is >= 5% (07_location_win_frequency.py). Run from scripts/.
suppressMessages({ library(data.table); library(ggplot2) }); SFX <- Sys.getenv("P66_SUFFIX")   # "_multistart" for the 05b fits
R <- fread(paste0("../results/p66_source_location_win_frequency", SFX, ".csv"))[model == "Tobit"]; R[, wind := factor(wind, c("CM8", "CM10", "CM6", "CM6+15"))]
lim <- max(abs(R$heldout_dLL_vs_background))
g <- ggplot(R, aes(lon, lat)) + geom_tile(aes(fill = heldout_dLL_vs_background), width = 0.0007, height = 0.0005) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b", limits = c(-lim, lim), name = "held-out dLL\nvs background") +
  geom_point(data = R[win_frequency >= 0.05], aes(size = win_frequency), shape = 21, fill = NA, colour = "black") +
  scale_size_area(max_size = 8, name = "bootstrap\nwin frequency") + annotate("point", x = -104.938393, y = 39.797649, shape = 3, size = 4) +
  facet_wrap(~ wind, nrow = 1, labeller = label_both) + coord_quickmap() + theme_bw(10) +
  labs(title = "P66 candidate source cells, Tobit model: held-out gain over background (shared scale); + = loading rack (plan)", x = "longitude", y = "latitude")
ggsave(paste0("../results/p66_source_location_tobit_maps", SFX, ".png"), g, width = 15, height = 4.8, dpi = 150)
