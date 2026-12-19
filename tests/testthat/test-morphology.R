test_that("tessellation gives one non-overlapping cell per building", {
  b <- loomtown$buildings[1:60, ]
  cells <- tessellate(b)
  expect_equal(nrow(cells), 60L)
  expect_setequal(cells$building_id, b$building_id)
  tot <- sum(as.numeric(sf::st_area(cells)))
  uni <- as.numeric(sf::st_area(sf::st_union(cells)))
  expect_equal(tot, uni, tolerance = 1e-6)
  own <- sf::st_intersects(sf::st_point_on_surface(sf::st_geometry(b)), cells)
  expect_true(all(mapply(function(k, v) cells$building_id[v[1]] == b$building_id[k],
                         seq_along(own), own)))
})

test_that("enclosed tessellation does not cross streets", {
  enc <- street_enclosures(loomtown$streets)
  expect_gt(nrow(enc), 30)
  cells <- tessellate(loomtown$buildings, enclosures = enc)
  inner <- sf::st_buffer(sf::st_geometry(cells), -0.01)
  expect_equal(sum(lengths(sf::st_intersects(inner, loomtown$streets))), 0L)
  expect_false(anyNA(cells$enclosure_id))
})

test_that("morphological graph has place and movement layers", {
  g <- graph_morphology(loomtown$buildings, loomtown$streets)
  expect_setequal(loom_types(g), c("place", "movement"))
  expect_setequal(loom_relations(g)$name, c("touches", "connects", "faces"))
  faced <- unique(loom_edges(g, "faces")$from)
  expect_equal(length(faced), nrow(loom_nodes(g, "place")))
  ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
  s <- graph_morphology(loomtown$buildings, loomtown$streets, center = ctr,
                        distance = 200)
  expect_lt(nrow(loom_nodes(s, "movement")), nrow(loomtown$streets))
  expect_lt(nrow(loom_nodes(s, "place")), nrow(loomtown$buildings))
})
