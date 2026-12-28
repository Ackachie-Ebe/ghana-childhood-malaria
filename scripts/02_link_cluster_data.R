# Link malaria test counts to survey locations and covariates, Ghana DHS 2022
# Run after scripts/01_cluster_counts.R from the same project folder.
# The cluster-level result stays in R. The console shows only totals.

library(dplyr)

# Match the cluster number in the test data to the same number in the GPS file.
gps <- sf::st_read("data/raw/DHS_2022_Cluster_shapefiles/GHGE8AFL.shp",
                   quiet = TRUE)
stopifnot(!anyDuplicated(gps$DHSCLUST), !anyDuplicated(cluster_rdt$DHSCLUST),
          all(cluster_rdt$DHSCLUST %in% gps$DHSCLUST))

survey_points <- left_join(gps, cluster_rdt, by = "DHSCLUST") %>%
  filter(!is.na(rdt_pct), !is.na(LONGNUM), !is.na(LATNUM),
         !(LONGNUM == 0 & LATNUM == 0))

# The covariate file uses DHSID, a second cluster identifier in the GPS file.
covariates <- read.csv("data/raw/GHGC8AFL/GHGC8AFL.csv") %>%
  select(DHSID, Aridity_2020, Enhanced_Vegetation_Index_2020,
         ITN_Coverage_2020, Mean_Temperature_2020, Precipitation_2020,
         Travel_Times)

stopifnot(!anyNA(survey_points$DHSID), !anyDuplicated(survey_points$DHSID),
          !anyDuplicated(covariates$DHSID),
          all(survey_points$DHSID %in% covariates$DHSID))
cluster_covariates_2022 <- left_join(survey_points, covariates, by = "DHSID")

# Check that the joins preserved the analytic sample from script 01.
stopifnot(nrow(cluster_covariates_2022) == nrow(cluster_rdt),
          sum(cluster_covariates_2022$tested) == sum(cluster_rdt$tested),
          sum(cluster_covariates_2022$positive) == sum(cluster_rdt$positive))

print(c(gps_records = nrow(gps),
        linked_clusters = nrow(cluster_covariates_2022),
        tested = sum(cluster_covariates_2022$tested),
        positive = sum(cluster_covariates_2022$positive)))
