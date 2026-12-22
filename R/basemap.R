# Base map for the paper's map figures (base graphics, longitude/latitude axes).
# Tiles: OpenStreetMap standard tiles (tile.openstreetmap.org), map data (c) OpenStreetMap contributors, ODbL; fetched once and cached (OSM tile usage policy).
# The tiles are converted to grey and lightened (grey_mix) so the data drawn on top stay readable.
# The first call for a map extent downloads the tiles through the maptiles package and stores the mosaic, reprojected to longitude/latitude,
# as data/external/basemap/<name>.tif. Later runs read that file, so the figure does not change if the tile service changes.
# Those files are kept out of git (.gitignore); delete one to fetch the tiles again.
# Usage: after plot(NA, ...) has set up the axes, call basemap(name); it fills the plotting region (par("usr")) and writes the attribution.
basemap <- function(name, zoom = 15, provider = "OpenStreetMap", grey_mix = 0.45, alpha = 1, attribution = TRUE, cex = 0.45) {
  dir <- file.path(REPO, "data", "external", "basemap"); dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  f <- file.path(dir, paste0(name, ".tif")); u <- par("usr")
  if (!file.exists(f)) {
    bb <- sf::st_as_sfc(sf::st_bbox(c(xmin = u[1], ymin = u[3], xmax = u[2], ymax = u[4]), crs = sf::st_crs(4326)))
    t <- maptiles::get_tiles(bb, provider = provider, zoom = zoom, crop = FALSE, cachedir = file.path(dir, "tile_cache"))
    t <- terra::project(t[[1:3]], "EPSG:4326", method = "bilinear"); g <- 0.30*t[[1]] + 0.59*t[[2]] + 0.11*t[[3]]
    g <- round(255*grey_mix + (1 - grey_mix)*g); terra::writeRaster(c(g, g, g), f, overwrite = TRUE, datatype = "INT1U") }
  r <- terra::rast(f); terra::plotRGB(r, add = TRUE, alpha = alpha, smooth = TRUE)
  box()
  if (attribution) text(u[2], u[3], "Base map \u00a9 OpenStreetMap contributors", adj = c(1.02, -0.5), cex = cex, col = "grey25")
  invisible(f) }
