# Build the common prediction grid for the Ghana 2022 malaria models.
# Run after scripts 03 and 05 in the same project session.

# The 2019 net-use raster is the project's proxy for DHS ITN_Coverage_2020.
net_file <- list.files("data/raw", pattern = "Use_GHA_2019\\.tiff$",
                       recursive = TRUE, full.names = TRUE)
stopifnot(length(net_file) == 1)
itnet_2019 <- raster::raster(net_file)
travel_2015 <- raster::raster("data/raw/2015_accessibility_to_cities/2015_accessibility_to_cities_v1.0.tif")
travel_ghana <- raster::crop(travel_2015, itnet_2019)

# Average travel time over each 5-by-5 block, then use its centre as a location.
pred_grid_2022 <- raster::aggregate(travel_ghana, fact = 5, fun = mean, na.rm = TRUE)
dp_2022 <- as.data.frame(raster::rasterToPoints(pred_grid_2022))
names(dp_2022) <- c("lon", "lat", "travel_minutes")
dp_2022 <- sf::st_as_sf(dp_2022, coords = c("lon", "lat"), crs = 4326)
dp_2022 <- sf::st_transform(dp_2022, sf::st_crs(ghana_outline))
dp_2022 <- sf::st_filter(dp_2022, ghana_outline)

# Read net use and the climate ratio at each centre inside Ghana.
pred_lonlat <- sf::st_coordinates(sf::st_transform(dp_2022, 4326))
dp_2022$itn_use_2019 <- raster::extract(itnet_2019, pred_lonlat)
dp_2022$aridity_ratio_2020 <- raster::extract(aridity_ratio_2020, pred_lonlat)

# Use the same locations for both models so their maps cover the same area.
keep <- with(dp_2022, complete.cases(travel_minutes, itn_use_2019, aridity_ratio_2020))
dp_model_2022 <- dp_2022[keep, ]
print(c(total = nrow(dp_2022), ready = nrow(dp_model_2022), excluded = sum(!keep)))

# Link each retained grid centre to the vertices of Mesh 4.
pred_xy_2022 <- sf::st_coordinates(dp_model_2022)
Ap_2022 <- INLA::inla.spde.make.A(mesh = mesh4_2022, loc = pred_xy_2022)
stopifnot(nrow(Ap_2022) == nrow(dp_model_2022), ncol(Ap_2022) == mesh4_2022$n)
print(c(prediction_rows = nrow(Ap_2022), mesh_vertices = ncol(Ap_2022),
        fully_linked = sum(abs(Matrix::rowSums(Ap_2022) - 1) < 1e-6)))
