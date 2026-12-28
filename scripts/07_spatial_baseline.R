# Spatial baseline model for childhood malaria rapid-test positivity in Ghana.
# Run after scripts 01-06 in the same RStudio project session.
library(INLA)

# Use counts and covariates in the same cluster order as the mesh weights.
survey_data <- sf::st_drop_geometry(clusters_utm)
predictors <- c("ITN_Coverage_2020", "Travel_Times", "aridity_ratio_2020")
stopifnot(nrow(survey_data) == nrow(A_2022),
          nrow(dp_model_2022) == nrow(Ap_2022))

# Observed locations have a number tested and a number positive.
stk_est_2022 <- inla.stack(
  tag = "est",
  data = list(y = survey_data$positive, numtrials = survey_data$tested),
  A = list(1, A_2022),
  effects = list(data.frame(b0 = 1, survey_data[predictors]), index_2022)
)

# Prediction locations have no observed tests. Keep the three predictors in
# the stack for the later adjusted model; the baseline formula uses only b0 and s.
stk_pred_2022 <- inla.stack(
  tag = "pred",
  data = list(y = NA, numtrials = NA),
  A = list(1, Ap_2022),
  effects = list(
    data.frame(b0 = 1,
               ITN_Coverage_2020 = dp_model_2022$itn_use_2019,
               Travel_Times = dp_model_2022$travel_minutes,
               aridity_ratio_2020 = dp_model_2022$aridity_ratio_2020),
    index_2022
  )
)

stk_full_2022 <- inla.stack(stk_est_2022, stk_pred_2022)
stack_data <- inla.stack.data(stk_full_2022)
survey_rows <- inla.stack.index(stk_full_2022, tag = "est")$data
pred_rows <- inla.stack.index(stk_full_2022, tag = "pred")$data
print(c(survey_clusters = length(survey_rows), prediction_locations = length(pred_rows)))

# b0 is the intercept. The spatial effect s varies across Mesh 4.
fit_spatial0_2022 <- inla(
  y ~ 0 + b0 + f(s, model = spde_2022),
  family = "binomial",
  Ntrials = stack_data$numtrials,
  data = stack_data,
  control.predictor = list(A = inla.stack.A(stk_full_2022), compute = TRUE, link = 1),
  control.compute = list(dic = TRUE, waic = TRUE, cpo = TRUE)
)

cat("\nSpatial intercept on the log-odds scale\n")
print(round(fit_spatial0_2022$summary.fixed["b0", c("mean", "0.025quant", "0.975quant")], 3))

# Read only prediction rows for the two baseline maps. Convert the posterior
# mean probability to percent and its standard deviation to percentage points.
pred_summary <- fit_spatial0_2022$summary.fitted.values[pred_rows, ]
dp_model_2022$spatial0_pct <- 100 * pred_summary[, "mean"]
dp_model_2022$sd0_pp <- 100 * pred_summary[, "sd"]
stopifnot(nrow(pred_summary) == nrow(dp_model_2022),
          all(dp_model_2022$spatial0_pct >= 0 & dp_model_2022$spatial0_pct <= 100),
          all(is.finite(dp_model_2022$sd0_pp) & dp_model_2022$sd0_pp >= 0))
print(c(locations_with_predictions = nrow(pred_summary)))
