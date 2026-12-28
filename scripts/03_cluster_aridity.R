# Annual rainfall-to-potential-evapotranspiration ratio, Ghana study area, 2020
# Run from the project root. Packages: raster, ncdf4, sf and ggplot2.
# Run script 02 first to also attach the ratio to the survey clusters.

# Open the CRU TS 4.05 monthly series. Layers 109-120 are Jan-Dec 2020.
rain <- raster::brick("data/raw/Precipitation/cru_ts4.05.2011.2020.pre.dat.nc",
                      varname = "pre")
pet <- raster::brick("data/raw/Precipitation/cru_ts4.05.2011.2020.pet.dat.nc",
                     varname = "pet")

# Use the exact grid extent of the project's two saved monthly Ghana-area rasters.
# Bounds are western/eastern longitude, then southern/northern latitude.
study_area <- raster::extent(-3.5, 1.5, 4.5, 11.5)
rain_2020 <- raster::crop(rain[[109:120]], study_area)
pet_2020 <- raster::crop(pet[[109:120]], study_area)

# Rainfall is in mm per month. PET is in mm per day, so multiply each
# monthly PET value by the number of days in that month before adding.
days_2020 <- c(31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
annual_rain <- raster::calc(rain_2020, sum)
annual_pet <- raster::calc(pet_2020, function(x) sum(x * days_2020),
                           forceapply = TRUE)
aridity_ratio_2020 <- annual_rain / annual_pet

# Check the range on the full study-area grid before clipping it for display.
print(round(range(raster::values(aridity_ratio_2020), na.rm = TRUE), 4))

# Readers with the survey data can also assign the ratio to each survey cluster.
if (exists("cluster_covariates_2022")) {
  cluster_xy <- cbind(cluster_covariates_2022$LONGNUM, cluster_covariates_2022$LATNUM)
  cluster_covariates_2022$aridity_ratio_2020 <- raster::extract(aridity_ratio_2020, cluster_xy)
  print(c(clusters = nrow(cluster_covariates_2022),
          with_ratio = sum(is.finite(cluster_covariates_2022$aridity_ratio_2020))))
} else {
  message("Drawing the climate map. To include the cluster counts, run scripts 01 and 02 first.")
}

# Draw the map using the same regional boundaries as the malaria analysis.
regions_for_map <- sf::st_read("data/raw/gha_admbnda_adm1_gss_20210308.shp", quiet = TRUE)
regions_for_map <- sf::st_transform(regions_for_map, 32630)
ghana_border <- sf::st_union(sf::st_geometry(sf::st_make_valid(regions_for_map)))

# Clip the edges of the grid cells to Ghana's outline for display.
display_raster <- aridity_ratio_2020
names(display_raster) <- "ratio"
cells <- sf::st_as_sf(raster::rasterToPolygons(display_raster, na.rm = FALSE))
cells <- sf::st_transform(cells, sf::st_crs(ghana_border))
sf::st_agr(cells) <- "constant"
ghana_cells <- sf::st_intersection(cells, ghana_border)

library(ggplot2)
aridity_map <- ggplot() +
  geom_sf(data = ghana_cells, aes(fill = ratio), colour = NA) +
  geom_sf(data = sf::st_sf(geometry = ghana_border), fill = NA,
          colour = "#34423F", linewidth = 0.35) +
  scale_fill_gradient2(name = "Rainfall / PET", midpoint = 1, limits = c(0.5, 1.5),
                       breaks = c(0.5, 0.75, 1, 1.25, 1.5),
                       low = "#8C3D20", mid = "#F7F0D8", high = "#146366",
                       na.value = "grey85") +
  labs(title = "Aridity in Ghana, 2020",
       subtitle = "Annual rainfall divided by annual potential evapotranspiration (PET)",
       caption = "At 1.00, annual rainfall equals annual PET. Grey cells have missing climate data.\nClimate data: CRU TS v4.05, 0.5-degree grid.") +
  theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 18),
        plot.caption = element_text(hjust = 0),
        plot.margin = margin(14, 14, 14, 14))

dir.create("outputs/maps", recursive = TRUE, showWarnings = FALSE)
map_file <- "outputs/maps/ghana-aridity-2020.png"
ggsave(map_file, plot = aridity_map, width = 8, height = 7, units = "in",
       dpi = 300, bg = "white")
message("Saved ", map_file)
