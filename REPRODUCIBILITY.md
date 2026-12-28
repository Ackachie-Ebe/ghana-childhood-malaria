# Reproducing the Ghana childhood malaria analysis

The two public maps come from the spatial baseline model. The travel-time estimate comes from a separate model that includes three predictors and a spatial effect. You can explore the results in a browser or follow the R scripts below to reproduce them.

[Predicted test positivity](https://ackachie-ebe.github.io/ghana-childhood-malaria/baseline-positivity.html) · [Prediction uncertainty](https://ackachie-ebe.github.io/ghana-childhood-malaria/baseline-uncertainty.html) · [Four-model comparison](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/results/model-comparison.csv)

## Prepare the local inputs

Start from a local copy of the repository. The scripts expect the following paths **inside `data/raw/`**. Keep each shapefile together with its companion files, including the `.dbf`, `.shx` and `.prj`. Household records and survey-cluster coordinates stay in the researcher's local project. Researchers can request their own access through the [Ghana DHS 2022 catalogue](https://microdata.worldbank.org/catalog/6122/study-description).

| Input | Path inside `data/raw/` | Source |
| --- | --- | --- |
| Household-member recode | `GHPR8ADT/GHPR8AFL.DTA` | Ghana DHS 2022, household-member file |
| Survey-cluster locations | `DHS_2022_Cluster_shapefiles/GHGE8AFL.shp` | Ghana DHS 2022, GPS file |
| Survey-cluster covariates | `GHGC8AFL/GHGC8AFL.csv` | Ghana DHS 2022, geospatial covariates extract |
| Regional boundaries | `gha_admbnda_adm1_gss_20210308.shp` | Ghana Statistical Service, March 2021. [Boundary dataset](https://data.humdata.org/dataset/cod-ab-gha) |
| Monthly rainfall | `Precipitation/cru_ts4.05.2011.2020.pre.dat.nc` | Climatic Research Unit (University of East Anglia) and Met Office. [CRU TS 4.05 precipitation archive](https://crudata.uea.ac.uk/cru/data/hrg/cru_ts_4.05/cruts.2103051243.v4.05/pre/) |
| Monthly potential evapotranspiration (PET) | `Precipitation/cru_ts4.05.2011.2020.pet.dat.nc` | Same CRU release. [PET archive](https://crudata.uea.ac.uk/cru/data/hrg/cru_ts_4.05/cruts.2103051243.v4.05/pet/) |
| Travel time to cities, in minutes | `2015_accessibility_to_cities/2015_accessibility_to_cities_v1.0.tif` | Select **Travel time to cities** in the [Malaria Atlas Project download table](https://malariaatlas.org/project-resources/accessibility-to-healthcare/). |
| Net use in Ghana, 2019 | `202106_Africa_Insecticide_Treated_Net_Use_GHA_2019.tiff` in any subfolder, with a single matching copy | Ghana-clipped file from the project's `clippedlayers.zip`. [Background on the net-use estimates](https://www.nature.com/articles/s41467-021-23707-7) |

Extract the climate downloads to their `.nc` files. The models use the 2020 rainfall-to-PET ratio. At survey locations the adjusted model uses the DHS variable `ITN_Coverage_2020`. At prediction locations the grid preparation uses the 2019 net-use raster as a proxy. This choice determines which locations have complete inputs.

## Run the scripts

The analysis used R 4.6.1 and R-INLA 26.8.7. The scripts also use `dplyr`, `haven`, `sf`, `raster`, `ncdf4`, `ggplot2`, `fmesher`, `Matrix`, `leaflet` and `htmlwidgets`. The self-contained HTML export uses Pandoc. [R-INLA installation instructions](https://www.r-inla.org/download/)

Open RStudio in the folder containing `scripts/` and `data/`. In a fresh R session, run these lines in order. Later scripts use objects created by earlier ones.

```r
source("scripts/01_cluster_counts.R")
source("scripts/02_link_cluster_data.R")
source("scripts/03_cluster_aridity.R")
source("scripts/04_nonspatial_models.R")
source("scripts/05_spatial_mesh.R")
source("scripts/06_prediction_grid.R")
source("scripts/07_spatial_baseline.R")
source("scripts/08_export_baseline_maps.R")
source("scripts/09_spatial_adjusted.R")
source("scripts/10_model_comparison.R")
```

## Check the results

| After script | Check against the original run |
| --- | --- |
| 01–02 | 4,397 children aged 6–59 months with valid rapid tests, including 894 positive, across 615 linked clusters. These are unweighted sample counts. |
| 03 | The annual rainfall-to-PET ratio ranges from 0.5892 to 1.4047 across the study-area grid before clipping for display. The figure is saved as `outputs/maps/ghana-aridity-2020.png`. |
| 05–06 | The fitted mesh has 791 vertices. Of 11,318 candidate locations, 11,010 have all three predictor values and 308 are excluded. |
| 07–08 | Each baseline map has 11,010 populated cells. Open `outputs/maps/baseline-positivity.html` for predicted positivity (%) and `outputs/maps/baseline-uncertainty.html` for its posterior standard deviation (percentage points). |
| 09 | For 30 additional minutes of travel time to a city, the adjusted odds ratio is 1.16 (95% credible interval 1.07–1.25). |
| 10 | The spatial model with all three predictors has the lowest DIC (1659.79) and WAIC (1688.57). The full four-row table is saved to `outputs/results/model-comparison.csv`. |
