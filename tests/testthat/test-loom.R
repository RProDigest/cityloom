test_that("loom() validates its inputs", {
  p <- rand_pts(3)
  expect_s3_class(loom(list(a = p)), "loom")
  expect_error(loom(list(p)), "named list")
  expect_error(loom(list(a = data.frame(x = 1))), "sf")
  expect_error(loom(list(a = p), list("a|r|b" = data.frame(from = 1, to = 2))),
               "not in `nodes`")
  expect_error(loom(list(a = p), list("a|r|a" = data.frame(from = 1, to = 9))),
               "not node ids")
  expect_error(loom(list(a = p), list("bad" = data.frame(from = 1, to = 2))),
               "src\\|rel\\|dst")
})

test_that("accessors, print and summary work", {
  g <- graph_delaunay(loomtown$pois)
  expect_true(is_loom(g))
  expect_equal(loom_types(g), "node")
  expect_s3_class(loom_nodes(g), "sf")
  expect_s3_class(loom_edges(g, "delaunay"), "sf")
  expect_error(loom_edges(g, "nope"), "No relation")
  expect_output(print(g), "homogeneous")
  s <- summary(g)
  expect_equal(s$types$n_nodes, 40L)
  expect_output(print(s), "Relations")
})

test_that("weave merges layers and rejects clashing ids", {
  a <- graph_knn(loomtown$pois, k = 2, type = "poi")
  b <- graph_contiguity(loomtown$zones, type = "zone")
  g <- weave(a, b, stop = loomtown$stops)
  expect_setequal(loom_types(g), c("poi", "zone", "stop"))
  expect_equal(nrow(loom_relations(g)), 2L)
  c2 <- graph_knn(loomtown$zones, k = 2, type = "poi")
  expect_error(weave(a, c2), "clashing")
  expect_error(weave(a, loomtown$stops), "named")
})

test_that("subset and rename keep the graph consistent", {
  g <- graph_delaunay(loomtown$pois)
  s <- loom_subset(g, list(node = as.character(1:10)))
  e <- loom_edges(s)
  expect_true(all(c(e$from, e$to) %in% as.character(1:10)))
  r <- loom_rename(g, types = c(node = "poi"), relations = c(delaunay = "dt"))
  expect_equal(names(r$edges), "poi|dt|poi")
  h <- loom_subset(weave(g, z = loomtown$zones), list(z = character()),
                   drop_empty = TRUE)
  expect_equal(loom_types(h), "node")
})

test_that("loom_utm projects longitude/latitude data", {
  p <- sf::st_sfc(sf::st_point(c(28.04, -26.2)), crs = 4326)
  expect_equal(sf::st_crs(loom_utm(p))$epsg, 32735L)
  q <- sf::st_sfc(sf::st_point(c(2.35, 48.85)), crs = 4326)
  expect_equal(sf::st_crs(loom_utm(q))$epsg, 32631L)
  expect_identical(loom_utm(loomtown$pois), loomtown$pois)
  ll <- sf::st_as_sf(data.frame(x = c(28, 28.01, 28.02), y = c(-26, -26.01, -26)),
                     coords = c("x", "y"), crs = 4326)
  expect_error(graph_knn(ll), "longitude")
})
