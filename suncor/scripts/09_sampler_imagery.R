# Annotated NAIP image of the south fence with the Method 325 samplers marked by mean benzene (ug/m3). R port of 09_sampler_imagery.py.
# Image: USGS National Map NAIP service (public domain), kept in raw/naip/south_fence_wide.jpg; downloaded only when that file is absent and ALLOW_DOWNLOAD=1.
suppressMessages(library(data.table)); stopifnot(requireNamespace("jpeg", quietly = TRUE))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(getwd(), "suncor")); JPG <- file.path(BASE, "raw", "naip", "south_fence_wide.jpg")
lat0 <- 39.8; lon0 <- -104.9470; h <- 420; N <- 1600; dla <- h/110540; dlo <- h/(111320*cos(39.8*pi/180))          # centre and half-width (m)
if (!file.exists(JPG)) { if (Sys.getenv("ALLOW_DOWNLOAD") != "1") stop("image not found: ", JPG, " (set ALLOW_DOWNLOAD=1 to fetch it from the USGS National Map)"); dir.create(dirname(JPG), recursive = TRUE, showWarnings = FALSE)
  download.file(sprintf("https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPImagery/ImageServer/exportImage?bbox=%.10f,%.10f,%.10f,%.10f&bboxSR=4326&imageSR=4326&size=%d,%d&format=jpg&f=image", lon0 - dlo, lat0 - dla, lon0 + dlo, lat0 + dla, N, N), JPG, mode = "wb") }
S <- fread(file.path(BASE, "results", "method325_benzene_samples.csv"))[SamplerType == "Regular Monitor" & is.finite(lat) & is.finite(benz)]
M <- S[, .(lat = lat[.N], lon = lon[.N], mean = mean(benz)), by = SamplerName][, `:=`(x = (lon - (lon0 - dlo))/(2*dlo)*N, y = ((lat0 + dla) - lat)/(2*dla)*N)]; IN <- M[x >= 0 & x < N & y >= 0 & y < N]
png(file.path(BASE, "results", "method325_south_fence_naip.png"), width = N, height = N); par(mar = c(0, 0, 0, 0), xaxs = "i", yaxs = "i"); plot(NA, xlim = c(0, N), ylim = c(N, 0), axes = FALSE, xlab = "", ylab = "", asp = 1)
rasterImage(jpeg::readJPEG(JPG), 0, N, N, 0); co <- IN[, fifelse(mean > 2.2, "#E61E1E", "#1E78FF")]; symbols(IN$x, IN$y, circles = rep(16, nrow(IN)), inches = FALSE, add = TRUE, fg = co, lwd = 6)
lab <- sprintf("%s %.1f", IN$SamplerName, IN$mean); rect(IN$x + 20, IN$y - 18, IN$x + 28 + strwidth(lab, cex = 2.3), IN$y + 18, col = "white", border = NA); text(IN$x + 24, IN$y, lab, col = co, cex = 2.3, adj = c(0, 0.5))
rect(10, N - 60, 1290, N - 10, col = "white", border = NA); text(20, N - 35, "Method 325 benzene, mean 2022-2025 (ug/m3). Red: high south-fence samplers. NAIP imagery (USGS)", cex = 1.9, adj = c(0, 0.5)); invisible(dev.off())
fwrite(IN[, .(SamplerName, lat, lon, mean_benzene_ug_m3 = round(mean, 3))][order(SamplerName)], file.path(BASE, "results", "method325_south_fence_means.csv")); cat("ok", nrow(M), "samplers,", nrow(IN), "in the image\n")
