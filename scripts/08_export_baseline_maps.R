# Export the two Ghana childhood malaria maps from the spatial baseline model.
# Run after script 07 in the same RStudio session. Files go to outputs/maps/.
library(leaflet)

# Script 07 already converted the posterior mean to percent and the
# posterior standard deviation to percentage points.
map_xy <- sf::st_coordinates(sf::st_transform(dp_model_2022, 4326))
rdt_spatial0 <- raster::rasterize(map_xy, pred_grid_2022, field = dp_model_2022$spatial0_pct)
rdt_sd0 <- raster::rasterize(map_xy, pred_grid_2022, field = dp_model_2022$sd0_pp)

# Each prediction location should fill one cell in each map.
mapped_cells <- c(positivity_cells = sum(is.finite(raster::values(rdt_spatial0))),
                  uncertainty_cells = sum(is.finite(raster::values(rdt_sd0))))
print(mapped_cells)
stopifnot(all(mapped_cells == nrow(dp_model_2022)))

# Embed the coloured grid and Ghana's outline so the maps work without web tiles.
outline_lonlat <- sf::st_transform(ghana_outline, 4326)
make_baseline_map <- function(grid, values, colours, legend_title) {
  pal <- colorNumeric(colours, domain = values, na.color = "transparent")
  leaflet() %>%
    addRasterImage(grid, colors = pal, opacity = 1) %>%
    addPolygons(data = outline_lonlat, fill = FALSE, color = "#666666", weight = 1) %>%
    addLegend("topright", pal = pal, values = values, title = legend_title) %>%
    addScaleBar(position = "bottomleft")
}

baseline_web <- make_baseline_map(rdt_spatial0, dp_model_2022$spatial0_pct,
                                  c("lightblue", "navy"), "Predicted RDT positivity (%)")
uncertainty_web <- make_baseline_map(rdt_sd0, dp_model_2022$sd0_pp,
                                     c("lavender", "purple4"),
                                     "Uncertainty in RDT positivity<br>Posterior SD (percentage points)")

# Use the public filenames linked from the portfolio README.
dir.create("outputs/maps", recursive = TRUE, showWarnings = FALSE)
positivity_file <- "outputs/maps/baseline-positivity.html"
uncertainty_file <- "outputs/maps/baseline-uncertainty.html"
htmlwidgets::saveWidget(baseline_web, positivity_file, selfcontained = TRUE,
                        title = "Predicted childhood malaria RDT positivity in Ghana, 2022")
htmlwidgets::saveWidget(uncertainty_web, uncertainty_file, selfcontained = TRUE,
                        title = "Uncertainty in predicted childhood malaria RDT positivity in Ghana, 2022")

print(c(positivity_saved = file.exists(positivity_file),
        uncertainty_saved = file.exists(uncertainty_file)))
