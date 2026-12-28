# Adjusted spatial model for childhood malaria rapid-test positivity in Ghana.
# Run in the same RStudio session as script 07. Script 08 exports the baseline maps.
library(INLA)

# Use the same binomial counts, mesh and prediction grid as the spatial baseline.
# Add net coverage, travel time to a city, and the annual rainfall/PET ratio.
fit_spatial1_2022 <- INLA::inla(
  y ~ 0 + b0 + ITN_Coverage_2020 + Travel_Times + aridity_ratio_2020 +
    f(s, model = spde_2022),
  family = "binomial",
  Ntrials = stack_data$numtrials,
  data = stack_data,
  control.predictor = list(
    A = INLA::inla.stack.A(stk_full_2022),
    compute = TRUE,
    link = 1
  ),
  control.compute = list(dic = TRUE, waic = TRUE, cpo = TRUE)
)

# Use the increments reported in the project. Net coverage is recorded from 0 to 1.
change <- c(ITN_Coverage_2020 = 0.10, Travel_Times = 30, aridity_ratio_2020 = 0.10)
beta <- fit_spatial1_2022$summary.fixed[names(change), , drop = FALSE]

# The point estimate exponentiates the posterior mean log-odds coefficient.
# Transform the posterior 2.5th and 97.5th percentiles for the credible interval.
spatial_associations <- data.frame(
  change = c("Net coverage (+10 percentage points)",
             "Travel time to a city (+30 minutes)",
             "Aridity ratio (+0.10)"),
  adjusted_OR = exp(change * beta$mean),
  lower_95 = exp(change * beta[["0.025quant"]]),
  upper_95 = exp(change * beta[["0.975quant"]]),
  row.names = NULL
)

# Keep full precision in spatial_associations. Round only the console display.
cat("\nSpatially adjusted odds ratios and 95% credible intervals\n")
print(data.frame(change = spatial_associations$change,
                 round(spatial_associations[c("adjusted_OR", "lower_95", "upper_95")], 2)),
      row.names = FALSE)
