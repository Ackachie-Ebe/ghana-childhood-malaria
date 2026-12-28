# Annual rainfall-to-potential-evapotranspiration ratio, Ghana study area, 2020
# Run after 02_link_cluster_data.R from the project root. NetCDF input uses ncdf4.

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

# Assign each survey cluster the value of its climate grid cell.
cluster_xy <- cbind(cluster_covariates_2022$LONGNUM, cluster_covariates_2022$LATNUM)
cluster_covariates_2022$aridity_ratio_2020 <- raster::extract(aridity_ratio_2020, cluster_xy)

# The range covers the full study-area grid. The counts refer to survey clusters.
print(round(range(raster::values(aridity_ratio_2020), na.rm = TRUE), 4))
print(c(clusters = nrow(cluster_covariates_2022),
        with_ratio = sum(is.finite(cluster_covariates_2022$aridity_ratio_2020))))
