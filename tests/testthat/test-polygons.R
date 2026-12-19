test_that("contiguity follows queen and rook rules", {
  q <- graph_contiguity(loomtown$zones, "queen")
  r <- graph_contiguity(loomtown$zones, "rook")
  expect_equal(nrow(loom_edges(q)), 11L)
  expect_equal(nrow(loom_edges(r)), 7L)
  expect_true(all(loom_edges(r)$shared_length > 0))
  m <- graph_contiguity(loomtown$zones, min_shared = 210)
  expect_equal(nrow(loom_edges(m)), 4L)
  grp <- loomtown$zones
  grp$g <- c(1, 1, 1, 2, 2, 2)
  expect_equal(nrow(loom_edges(graph_contiguity(grp, "rook", group_col = "g"))), 4L)
  expect_error(graph_contiguity(loomtown$pois), "polygons")
})

test_that("containment assigns each building to one zone", {
  g <- graph_containment(loomtown$zones, loomtown$buildings,
                         feature_type = "building", feature_id = "building_id")
  e <- loom_edges(g)
  expect_equal(nrow(e), nrow(loomtown$buildings))
  expect_false(anyDuplicated(e$to) > 0)
  expect_true(all(e$to %in% loomtown$buildings$building_id))
  expect_error(graph_containment(loomtown$zones, loomtown$pois, "bad"), "predicate")
})

test_that("bridge_layers links every ordered pair of types", {
  g <- bridge_layers(list(a = loomtown$pois, b = loomtown$stops,
                          c = loomtown$zones), k = 1)
  expect_equal(nrow(loom_relations(g)), 6L)
  r <- bridge_layers(list(a = loomtown$pois, b = loomtown$stops),
                     method = "radius", radius = 100)
  expect_true(all(unlist(lapply(r$edges, `[[`, "weight")) <= 100))
  expect_error(bridge_layers(list(a = loomtown$pois, b = loomtown$stops),
                             method = "radius"), "radius")
})
