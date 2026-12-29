# Mapping childhood malaria test positivity in Ghana

**Enoch Ackachie-Ebe | 2022 Ghana Demographic and Health Survey**

A survey records what happened in the communities it reached. My question was how much those observations could tell us about the places between them. I used malaria rapid-test results from children aged 6–59 months to model geographic variation in test positivity and to show how uncertain the estimates were.

## Explore the interactive maps

- [Predicted malaria test positivity (%)](https://ackachie-ebe.github.io/ghana-childhood-malaria/baseline-positivity.html) — See how the model estimates rapid-test positivity among children aged 6–59 months across Ghana.
- [Uncertainty in the prediction (percentage points)](https://ackachie-ebe.github.io/ghana-childhood-malaria/baseline-uncertainty.html) — Darker purple marks places where the model’s estimate is less precise.

[Reproduce the analysis](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/REPRODUCIBILITY.md) · [Browse the R scripts](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/tree/main/scripts)

## From survey tests to a map

I analysed 4,397 children with valid rapid tests across 615 survey clusters. Of those tested, 894 had a positive result. These are counts from the analytic sample. I linked each cluster’s number of positive tests and number tested to its survey location and used Bayesian binomial models in R-INLA.

I prepared two maps from the spatial baseline model. One shows predicted test positivity. The other shows the posterior standard deviation in percentage points. I used a common set of 11,010 prediction locations with complete predictor data. Reading the maps together lets a reader see both the estimated level of positivity and how precisely the model estimates it.

## What the adjusted model showed

I examined travel time to a city, local insecticide-treated net coverage and a rainfall-to-potential-evapotranspiration ratio. An additional 30 minutes of travel time was associated with approximately 16% higher odds of a positive rapid test after accounting for the other predictors and spatial variation (adjusted odds ratio 1.16, 95% credible interval 1.07–1.25). Travel time here measures access to a city. The data do not establish that longer travel caused higher malaria test positivity.

My original comparison covered four models fitted to the same 615 survey clusters. The spatial baseline scored better on both model comparison criteria than the model with the three predictors alone. Adding net coverage, travel time to a city and aridity to the spatial baseline improved the fit further. DIC fell from 1674.31 to 1659.79 and WAIC fell from 1699.91 to 1688.57. Lower values are preferred for both criteria.

[View the four-model comparison table](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/results/model-comparison.csv)

### Sensitivity to differences between clusters

I refitted the adjusted spatial model with an independent random intercept for each of the 615 survey clusters. This allowed clusters to differ in their underlying test positivity even after accounting for net coverage, travel time, aridity and the shared spatial pattern.

| Adjusted model | Odds ratio per 30 additional minutes to a city | 95% credible interval | DIC | WAIC |
| --- | ---: | ---: | ---: | ---: |
| Spatial effect | 1.16 | 1.07–1.25 | 1659.79 | 1688.57 |
| Spatial effect and independent cluster intercept | 1.17 | 1.08–1.28 | 1620.74 | 1619.91 |

The travel-time estimate changed little, from 16% to 17% higher odds of a positive rapid test. Its credible interval widened slightly and remained above 1. Both fit criteria favoured the model with the additional cluster effect.

## A decision that mattered

The survey covariate for net coverage carries a 2020 label. I compared two net-use rasters with the survey-cluster values. The 2019 raster gave a closer match, so I documented it as a proxy when preparing the prediction data. The two baseline maps use the spatial effect and intercept. The travel-time estimates come from the adjusted spatial models.

## Modelling code

- [Fit the baseline and adjusted non-spatial models in R](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/scripts/04_nonspatial_models.R)
- [Build the spatial mesh and check the cluster locations in R](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/scripts/05_spatial_mesh.R)
- [Fit the spatial baseline model and predict malaria test positivity](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/scripts/07_spatial_baseline.R)
- [Fit the adjusted spatial model and test sensitivity to a cluster random effect](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/scripts/09_spatial_adjusted.R)
- [Compare the four original models using DIC and WAIC](https://github.com/Ackachie-Ebe/ghana-childhood-malaria/blob/main/scripts/10_model_comparison.R)

For the spatial analysis, I used a mesh with 791 vertices. I checked that all 615 survey clusters were linked to the mesh before using it for prediction.

## Data and acknowledgements

The survey was produced by Ghana Statistical Service and ICF. Researchers can consult the [2022 Ghana DHS data catalogue and access conditions](https://microdata.worldbank.org/catalog/6122/study-description). The household records and survey-cluster coordinates are held in the private analysis project.

I used the R workflow from the *Geospatial Modelling and Mapping Training Workshop*, facilitated by Prof. Justice Moses K. Aheto, to guide the spatial analysis. For this project, I linked rapid-test results from the 2022 Ghana Demographic and Health Survey to survey clusters and mapped predicted childhood malaria test positivity alongside its uncertainty. I also checked whether the association with travel time to a city held after allowing for additional variation between clusters.
