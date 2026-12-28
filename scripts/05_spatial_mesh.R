# Spatial mesh used in the 2022 Ghana childhood malaria models
# Run after scripts 01-03 in the same R session. Script 04 can also be run first.

# Script 02 created one point per cluster. Use metres to specify mesh distances.
clusters_utm <- sf::st_transform(cluster_covariates_2022, 32630)
coo_2022 <- sf::st_coordinates(clusters_utm)[, c("X", "Y")]

# Script 03 projected Ghana's regions into the same coordinate system.
# Dissolve their internal boundaries as in the original mesh comparison.
stopifnot(sf::st_crs(clusters_utm) == sf::st_crs(regions_for_map))
ghana_outline <- sf::st_union(sf::st_geometry(regions_for_map))
ghana_boundary <- fmesher::fm_as_segm(ghana_outline)

# Rebuild Mesh 4, the mesh passed to the spatial model in the original analysis.
mesh4_2022 <- fmesher::fm_mesh_2d_inla(
  loc = clusters_utm,
  boundary = ghana_boundary,
  max.edge = c(44000, 110000),
  offset = c(44000, 110000),
  cutoff = 11000
)

# Define the spatial effect on the mesh and link each cluster to its vertices.
spde_2022 <- INLA::inla.spde2.matern(mesh = mesh4_2022, alpha = 2, constr = TRUE)
index_2022 <- INLA::inla.spde.make.index("s", n.spde = spde_2022$n.spde)
A_2022 <- INLA::inla.spde.make.A(mesh = mesh4_2022, loc = coo_2022)

# The weights for a cluster inside the mesh should sum to one.
weight_sums <- Matrix::rowSums(A_2022)
stopifnot(nrow(A_2022) == nrow(clusters_utm),
          ncol(A_2022) == mesh4_2022$n, mesh4_2022$n == spde_2022$n.spde)
print(c(cluster_rows = nrow(A_2022), mesh_vertices = mesh4_2022$n,
        spatial_values = spde_2022$n.spde,
        fully_linked_clusters = sum(abs(weight_sums - 1) < 1e-6)))

# Inspect the triangles and survey locations in the local RStudio Plots pane.
plot(mesh4_2022)
points(coo_2022, col = "red", pch = 16, cex = 0.4)
