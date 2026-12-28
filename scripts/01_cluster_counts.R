# Childhood malaria rapid-test results by survey cluster, Ghana DHS 2022
# Run from the RStudio project folder containing data/raw/.
# Input: the Ghana DHS household-member recode (GHPR8AFL.DTA).
# Output: cluster_rdt in R and a printed summary of the analytic sample.

library(dplyr)

pr_2022 <- haven::read_dta("data/raw/GHPR8ADT/GHPR8AFL.DTA")

# Keep children aged 6-59 months who stayed in the selected household the
# previous night and had a negative (0) or positive (1) rapid test.
rdt_children <- subset(
  pr_2022,
  hv042 == 1 & hv103 == 1 &
    hc1 >= 6 & hc1 <= 59 &
    hml35 %in% c(0, 1)
)

# Count valid tests and positive results within each survey cluster.
# rdt_pct is the observed percentage among the children tested in that cluster.
stopifnot(!anyNA(rdt_children$hv001))
cluster_rdt <- rdt_children %>%
  group_by(DHSCLUST = as.integer(hv001)) %>%
  summarise(
    tested = n(),
    positive = sum(hml35 == 1),
    .groups = "drop"
  ) %>%
  mutate(rdt_pct = 100 * positive / tested)

# These are unweighted counts for checking the sample used in the project.
print(c(
  clusters = nrow(cluster_rdt),
  tested = sum(cluster_rdt$tested),
  positive = sum(cluster_rdt$positive)
))
