test_that("primal and dual street graphs are built", {
  g <- streets_to_graph(loomtown$streets)
  expect_equal(nrow(loom_edges(g)), nrow(loomtown$streets))
  expect_equal(sum(loom_edges(g)$weight),
               sum(as.numeric(sf::st_length(loomtown$streets))))
  d <- graph_dual(loomtown$streets)
  a <- loom_edges(d)$angle
  expect_true(all(a >= 0 & a <= 180))
  expect_true(any(abs(a) < 1e-6))
  expect_true(any(abs(a - 90) < 1e-6))
  expect_equal(as.character(unique(sf::st_geometry_type(loom_nodes(graph_dual(loomtown$streets, keep_lines = FALSE))))), "POINT")
  expect_error(streets_to_graph(loomtown$pois), "LINESTRING")
})

test_that("network distances are symmetric and at least straight-line", {
  p <- loomtown$pois[1:8, ]
  d <- network_distance_matrix(p, streets = loomtown$streets)
  expect_equal(d, t(d))
  e <- as.matrix(stats::dist(sf::st_coordinates(p)))
  expect_true(all(d + 1e-6 >= e))
})

test_that("distance filters and isochrones are consistent", {
  ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
  sub <- graph_filter_distance(loomtown$streets, ctr, 300)
  expect_true(all(loom_nodes(sub)$cost <= 300))
  big <- graph_filter_distance(loomtown$streets, ctr, 1e6)
  expect_equal(nrow(loom_nodes(big)), 51L)
  for (m in c("concave", "convex", "buffer")) {
    iso <- isochrone(loomtown$streets, ctr, 400, method = m)
    expect_true(as.numeric(sf::st_area(iso)) > 0)
    expect_true(lengths(sf::st_intersects(ctr, iso)) == 1)
  }
  a1 <- sf::st_area(isochrone(loomtown$streets, ctr, 200, method = "convex"))
  a2 <- sf::st_area(isochrone(loomtown$streets, ctr, 500, method = "convex"))
  expect_true(a2 > a1)
})
