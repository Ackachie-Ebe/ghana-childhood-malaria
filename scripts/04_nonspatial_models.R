# Childhood malaria rapid-test positivity, Ghana DHS 2022
# Run after scripts 01-03 in the same R session, with R-INLA installed.

# One row per survey cluster. Both models use the same children and clusters.
model_data <- sf::st_drop_geometry(cluster_covariates_2022)
fields <- c("tested", "positive", "ITN_Coverage_2020", "Travel_Times", "aridity_ratio_2020")
model_data <- model_data[fields]
stopifnot(all(complete.cases(model_data)), all(model_data$tested > 0),
          all(model_data$positive >= 0 & model_data$positive <= model_data$tested))
print(c(clusters = nrow(model_data), tested = sum(model_data$tested),
        positive = sum(model_data$positive)))

# Baseline: estimate one probability of a positive test for the analytic sample.
fit0_2022 <- INLA::inla(
  positive ~ 1,
  family = "binomial",
  Ntrials = model_data$tested,
  data = model_data,
  control.compute = list(dic = TRUE, waic = TRUE, cpo = TRUE)
)

# Convert the intercept from log-odds to a percentage.
quantiles <- c("0.5quant", "0.025quant", "0.975quant")
baseline_log_odds <- unlist(fit0_2022$summary.fixed["(Intercept)", quantiles])
baseline_pct <- 100 * plogis(baseline_log_odds)
names(baseline_pct) <- c("median_pct", "lower_95_pct", "upper_95_pct")
cat("\nBaseline positivity in the analytic sample (%)\n")
print(round(baseline_pct, 1))

# Adjusted: use the three cluster predictors. Neither model uses a spatial effect.
fit1_2022 <- INLA::inla(
  positive ~ ITN_Coverage_2020 + Travel_Times + aridity_ratio_2020,
  family = "binomial",
  Ntrials = model_data$tested,
  data = model_data,
  control.compute = list(dic = TRUE, waic = TRUE, cpo = TRUE)
)

# Odds ratios for a 10-percentage-point increase in net coverage,
# 30 extra minutes to a city, or a 0.10 increase in the aridity ratio.
increments <- c(ITN_Coverage_2020 = 0.10, Travel_Times = 30, aridity_ratio_2020 = 0.10)
coefficients <- as.matrix(fit1_2022$summary.fixed[names(increments), quantiles])
nonspatial_or <- exp(sweep(coefficients, 1, increments, "*"))
rownames(nonspatial_or) <- c("Net coverage (+10 percentage points)",
                            "Travel time to a city (+30 minutes)",
                            "Aridity ratio (+0.10)")
colnames(nonspatial_or) <- c("median_OR", "lower_95", "upper_95")
cat("\nNon-spatial adjusted odds ratios and 95% credible intervals\n")
print(round(nonspatial_or, 2))
