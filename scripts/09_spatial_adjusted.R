# Adjusted spatial model for childhood malaria rapid-test positivity in Ghana.
# Run in the same RStudio session as script 07. Script 08 exports the baseline maps.
library(INLA)
if (is.null(stack_data$cluster_id)) {
  stop("Run the revised script 07 to rebuild the stack with cluster_id, then run script 09.")
}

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

# Sensitivity analysis: give each observed cluster an independent Gaussian
# intercept in addition to the shared spatial field. Use INLA's default iid
# precision prior for the installed version. Keep all other fit settings fixed.
fit_spatial2_2022 <- INLA::inla(
  y ~ 0 + b0 + ITN_Coverage_2020 + Travel_Times + aridity_ratio_2020 +
    f(s, model = spde_2022) + f(cluster_id, model = "iid"),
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

# A 30-minute contrast, computed the same way for both models. The point
# estimate exponentiates the mean log-odds contrast. Limits are posterior quantiles.
travel_row <- function(fit, label) {
  travel <- fit$summary.fixed["Travel_Times", ]
  data.frame(model = label,
             OR_30min = exp(30 * travel$mean),
             lower_95 = exp(30 * travel[["0.025quant"]]),
             upper_95 = exp(30 * travel[["0.975quant"]]),
             DIC = fit$dic$dic, WAIC = fit$waic$waic)
}
cluster_sensitivity <- rbind(
  travel_row(fit_spatial1_2022, "Adjusted spatial"),
  travel_row(fit_spatial2_2022, "Adjusted spatial + cluster iid")
)
stopifnot(all(is.finite(as.matrix(cluster_sensitivity[-1]))))

# Save the comparison at full precision whatever the direction of the result.
results_dir <- file.path("outputs", "results")
dir.create(results_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.csv(cluster_sensitivity, file.path(results_dir, "cluster-sensitivity.csv"),
                 row.names = FALSE)
cat("\nTravel time to a city (+30 minutes): cluster-effect sensitivity analysis\n")
print(data.frame(model = cluster_sensitivity$model, round(cluster_sensitivity[-1], 2)),
      row.names = FALSE)

# Build the README paragraph from these fitted values so the text matches the table.
spatial_result <- cluster_sensitivity[1, ]
cluster_result <- cluster_sensitivity[2, ]
readme_note <- sprintf(paste0(
  "For 30 additional minutes of travel time to a city, the adjusted odds ratio was ",
  "%.2f (95%% credible interval %.2f to %.2f) with a spatial effect and ",
  "%.2f (%.2f to %.2f) after adding an independent random intercept for each ",
  "of the %d observed survey clusters. DIC was %.2f and %.2f, respectively, ",
  "and WAIC was %.2f and %.2f. The two published maps come from the spatial baseline model."),
  spatial_result$OR_30min, spatial_result$lower_95, spatial_result$upper_95,
  cluster_result$OR_30min, cluster_result$lower_95, cluster_result$upper_95,
  length(survey_rows), spatial_result$DIC, cluster_result$DIC,
  spatial_result$WAIC, cluster_result$WAIC)
writeLines(readme_note, file.path(results_dir, "cluster-sensitivity-readme.md"))
