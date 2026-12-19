test_that("metapath counts match manual matrix products", {
  g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 2,
                     source_types = "poi", target_types = "stop")
  m <- add_metapath(g, list(c("poi", "is_nearby", "stop"),
                            c("stop", "is_nearby", "poi")), name = "share")
  e <- loom_edges(m, "share")
  A <- table(factor(loom_edges(g)$from, loom_nodes(g, "poi")$node_id),
             factor(loom_edges(g)$to, loom_nodes(g, "stop")$node_id))
  P <- unclass(A) %*% t(unclass(A))
  diag(P) <- 0
  expect_equal(nrow(e), sum(P > 0))
  expect_equal(sum(e$n_paths), sum(P))
})

test_that("metapath accumulates edge attributes", {
  pts <- sf::st_as_sf(data.frame(x = c(0, 10, 20), y = 0), coords = c("x", "y"),
                      crs = 32735)
  e <- data.frame(from = c("1", "2"), to = c("2", "3"), weight = c(10, 10))
  g <- loom(list(n = pts), list("n|r|n" = e))
  m <- add_metapath(g, list("n|r|n", "n|r|n"), edge_attr = "weight", name = "two")
  me <- loom_edges(m, "two")
  expect_equal(nrow(me), 1L)
  expect_equal(me$weight, 20)
  expect_error(add_metapath(g, list("n|r|n")), "two steps")
})

test_that("cost-band metapaths respect thresholds", {
  g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 1)
  g <- weave(g, graph_delaunay(loomtown$stops, type = "stop"))
  r <- add_metapath_by_cost(g, "poi", threshold = 300, min_threshold = 50)
  w <- loom_edges(r, "reachable")$weight
  expect_true(all(w >= 50 & w <= 300))
  r2 <- add_metapath_by_cost(g, "poi", threshold = 300, relations = "is_nearby",
                             name = "same_stop")
  expect_true(all(loom_edges(r2, "same_stop")$weight <= 300))
})
