brute_gabriel <- function(xy) {
  n <- nrow(xy); out <- character()
  for (i in 1:(n - 1)) for (j in (i + 1):n) {
    m <- (xy[i, ] + xy[j, ]) / 2
    r2 <- sum((xy[i, ] - xy[j, ])^2) / 4
    d2 <- colSums((t(xy) - m)^2)
    d2[c(i, j)] <- Inf
    if (all(d2 >= r2)) out <- c(out, paste(i, j))
  }
  out
}
brute_rng <- function(xy) {
  n <- nrow(xy); D <- as.matrix(stats::dist(xy)); out <- character()
  for (i in 1:(n - 1)) for (j in (i + 1):n) {
    others <- setdiff(seq_len(n), c(i, j))
    if (!any(pmax(D[i, others], D[j, others]) < D[i, j])) out <- c(out, paste(i, j))
  }
  out
}

test_that("Gabriel and RNG match brute force", {
  p <- rand_pts(35, seed = 3)
  xy <- sf::st_coordinates(p)
  expect_setequal(pair_keys(loom_edges(graph_gabriel(p))), brute_gabriel(xy))
  expect_setequal(pair_keys(loom_edges(graph_rng(p))), brute_rng(xy))
})

test_that("beta-skeletons nest between Delaunay, Gabriel and RNG", {
  p <- rand_pts(40, seed = 4)
  dt <- pair_keys(loom_edges(graph_delaunay(p)))
  ga <- pair_keys(loom_edges(graph_gabriel(p)))
  b15 <- pair_keys(loom_edges(graph_beta_skeleton(p, 1.5)))
  rn <- pair_keys(loom_edges(graph_rng(p)))
  em <- pair_keys(loom_edges(graph_emst(p)))
  expect_true(all(ga %in% dt))
  expect_true(all(b15 %in% ga))
  expect_true(all(rn %in% b15))
  expect_true(all(em %in% rn))
  expect_length(em, 39)
  expect_lte(length(dt), 3 * 40 - 6)
  expect_error(graph_beta_skeleton(p, 0.5), ">= 1")
})

test_that("EMST has the minimum total length", {
  p <- rand_pts(25, seed = 5)
  D <- as.matrix(stats::dist(sf::st_coordinates(p)))
  full <- igraph::graph_from_adjacency_matrix(D, mode = "undirected", weighted = TRUE)
  best <- sum(igraph::E(igraph::mst(full))$weight)
  expect_equal(sum(loom_edges(graph_emst(p))$weight), best)
})

test_that("kNN graphs are correct", {
  p <- rand_pts(30, seed = 6)
  g <- graph_knn(p, k = 3)
  e <- loom_edges(g)
  D <- as.matrix(stats::dist(sf::st_coordinates(p)))
  diag(D) <- Inf
  nn1 <- apply(D, 1, which.min)
  expect_true(all(paste(pmin(seq_len(30), nn1), pmax(seq_len(30), nn1)) %in% pair_keys(e)))
  expect_false(any(duplicated(pair_keys(e))))
  m <- graph_knn(p, k = 3, mutual = TRUE)
  expect_true(all(pair_keys(loom_edges(m)) %in% pair_keys(e)))
  man <- graph_knn(p, k = 2, metric = "manhattan")
  expect_true(all(loom_edges(man)$weight >= 0))
  b <- graph_knn(p, k = 2, target = loomtown$stops[1:4, ], type = "a", target_type = "b")
  expect_equal(nrow(loom_edges(b)), 60L)
  expect_true(isTRUE(attr(b, "directed")))
  expect_error(graph_knn(p, target = p, type = "x", target_type = "x"), "differ")
})

test_that("radius and Waxman graphs behave", {
  p <- rand_pts(30, seed = 7)
  g <- graph_radius(p, 200)
  expect_true(all(loom_edges(g)$weight <= 200))
  D <- as.matrix(stats::dist(sf::st_coordinates(p)))
  expect_equal(nrow(loom_edges(g)), sum(D[upper.tri(D)] <= 200))
  set.seed(99); before <- runif(1); set.seed(99)
  w1 <- graph_waxman(p, beta = 0.8, r0 = 200, seed = 1)
  after <- runif(1)
  expect_equal(before, after)
  w2 <- graph_waxman(p, beta = 0.8, r0 = 200, seed = 1)
  expect_identical(loom_edges(w1)$from, loom_edges(w2)$from)
  expect_error(graph_waxman(p, beta = 2, r0 = 1), "beta")
  t2 <- graph_radius(p, 300, target = loomtown$pois[1:3, ] , type = "a", target_type = "b")
  expect_s3_class(t2, "loom")
})

test_that("network metric uses street distances", {
  p <- loomtown$pois[1:12, ]
  g <- graph_knn(p, k = 2, metric = "network", network = loomtown$streets)
  ge <- graph_knn(p, k = 2)
  expect_gte(mean(loom_edges(g)$weight), mean(loom_edges(ge)$weight))
  d <- graph_delaunay(p, metric = "network", network = loomtown$streets)
  expect_true(all(is.finite(loom_edges(d)$weight)))
  expect_error(graph_delaunay(p, metric = "network"), "needs a `network`")
})

test_that("polygons and duplicate points are handled", {
  g <- graph_delaunay(loomtown$buildings)
  expect_equal(nrow(loom_nodes(g)), nrow(loomtown$buildings))
  dup <- rbind(rand_pts(5), rand_pts(5)[1, ])
  expect_s3_class(graph_delaunay(dup), "loom")
  expect_s3_class(graph_delaunay(rand_pts(2)), "loom")
})
