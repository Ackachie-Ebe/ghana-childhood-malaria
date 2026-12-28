# Compare the four binomial models for Ghana childhood malaria test positivity.
# Run from the project root in the R session used for scripts 04, 07 and 09.

# Check that the spatial likelihood uses the same observed counts as script 04.
# The prediction grid has no observed outcomes and contributes no test counts.
stopifnot(
  length(survey_rows) == nrow(model_data),
  all(stack_data$y[survey_rows] == model_data$positive),
  all(stack_data$numtrials[survey_rows] == model_data$tested),
  all(is.na(stack_data$y[pred_rows]))
)

models <- list(
  "Baseline only" = fit0_2022,
  "Three predictors only" = fit1_2022,
  "Spatial baseline" = fit_spatial0_2022,
  "Spatial with three predictors" = fit_spatial1_2022
)

model_comparison_final <- data.frame(
  Model = names(models),
  DIC = vapply(models, function(fit) fit$dic$dic, numeric(1)),
  WAIC = vapply(models, function(fit) fit$waic$waic, numeric(1)),
  row.names = NULL
)
stopifnot(all(is.finite(model_comparison_final$DIC)),
          all(is.finite(model_comparison_final$WAIC)))

# Keep full precision in the CSV and round the displayed table for reading.
results_dir <- file.path("outputs", "results")
dir.create(results_dir, recursive = TRUE, showWarnings = FALSE)
comparison_file <- file.path(results_dir, "model-comparison.csv")
utils::write.csv(model_comparison_final, comparison_file, row.names = FALSE)
print(transform(model_comparison_final, DIC = round(DIC, 2), WAIC = round(WAIC, 2)),
      row.names = FALSE)
message("Saved ", comparison_file)
