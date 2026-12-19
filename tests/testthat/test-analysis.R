test_that("loom_centrality adds global and local measures", {
  g <- streets_to_graph(loomtown$streets)
  g <- loom_centrality(g, c("degree", "strength", "betweenness", "closeness",
                            "harmonic", "eigenvector", "pagerank"))
  n <- loom_nodes(g)
  expect_true(all(c("degree", "strength", "betweenness", "closeness",
                    "harmonic", "eigenvector", "pagerank") %in% names(n)))
  ig <- igraph::as.igraph(g)
  expect_equal(n$degree, unname(igraph::degree(ig)))
  expect_equal(sum(n$pagerank), 1, tolerance = 1e-8)
  expect_true(all(n$betweenness >= 0))

  g <- loom_centrality(g, c("betweenness", "harmonic"), radius = 1e9)
  n <- loom_nodes(g)
  expect_equal(n$betweenness_r1000000000, n$betweenness)
  g <- loom_centrality(g, "betweenness", radius = 150)
  expect_true(all(loom_nodes(g)$betweenness_r150 <=
                    loom_nodes(g)$betweenness + 1e-9))
})

test_that("loom_centrality handles heterogeneous graphs and errors", {
  g <- graph_morphology(loomtown$buildings, loomtown$streets)
  g <- loom_centrality(g, "degree", weight = NULL, types = "place")
  expect_true("degree" %in% names(loom_nodes(g, "place")))
  expect_false("degree" %in% names(loom_nodes(g, "movement")))
  expect_error(loom_centrality(g, types = "nope"), "No node type")
  expect_error(loom_centrality(g, radius = -1), "positive")
})

test_that("loom_accessibility counts and decays", {
  o <- loomtown$zones
  d <- loomtown$stops
  a <- loom_accessibility(o, d, threshold = 1e9)
  expect_equal(a$access, rep(nrow(d), nrow(o)))
  a0 <- loom_accessibility(o, d, threshold = 0)
  expect_true(all(a0$access <= a$access))
  e <- loom_accessibility(o, d, decay = "exponential", beta = 200)
  dm <- sf::st_distance(sf::st_point_on_surface(sf::st_geometry(o)),
                        sf::st_geometry(d))
  D <- matrix(as.numeric(dm), nrow(o))
  expect_equal(e$access, rowSums(exp(-D / 200)), tolerance = 1e-6)
  expect_equal(e$access_nearest, apply(D, 1, min), tolerance = 1e-6)
  n <- loom_accessibility(loomtown$pois[1:5, ], loomtown$stops, threshold = 300,
                          metric = "network", network = loomtown$streets)
  expect_length(n$access, 5)
  expect_error(loom_accessibility(o, d), "threshold")
  expect_error(loom_accessibility(o, d, decay = "power"), "beta")
})

test_that("isochrone handles several thresholds, holes and bands", {
  ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
  iso <- isochrone(loomtown$streets, ctr, threshold = c(200, 500),
                   method = "buffer")
  expect_equal(iso$threshold, c(500, 200))
  expect_true(iso$area[1] >= iso$area[2])
  filled <- isochrone(loomtown$streets, ctr, 400, method = "buffer")
  holey <- isochrone(loomtown$streets, ctr, 400, method = "buffer",
                     fill_holes = FALSE)
  expect_true(filled$area >= holey$area)
  rings <- isochrone(loomtown$streets, ctr, c(200, 500), method = "buffer",
                     bands = TRUE)
  expect_equal(sum(rings$area), iso$area[1], tolerance = 1e-6)
  expect_error(isochrone(loomtown$streets, ctr, -1), "positive")
})

test_that("read_npy round-trips and loom_attach adds columns", {
  f <- tempfile(fileext = ".npy")
  m <- matrix(c(1.5, -2, 3, 4, 5, 6), 3)
  cityloom:::.write_npy(m, f)
  expect_identical(read_npy(f), m)
  i <- tempfile(fileext = ".npy")
  cityloom:::.write_npy(matrix(1:4, ncol = 1), i, "<i4")
  expect_equal(as.vector(read_npy(i)), 1:4)

  # a C-ordered int64 vector, as numpy writes by default
  c8 <- tempfile(fileext = ".npy")
  hdr <- "{'descr': '<i8', 'fortran_order': False, 'shape': (3,), }"
  hdr <- paste0(hdr, strrep(" ", 128 - 10 - nchar(hdr) - 1), "\n")
  con <- file(c8, "wb")
  writeBin(as.raw(c(0x93, charToRaw("NUMPY"), 1, 0)), con)
  writeBin(nchar(hdr), con, size = 2, endian = "little")
  writeBin(charToRaw(hdr), con)
  for (v in c(7, -1, 2^40)) {
    lo <- v %% 2^32
    hi <- (v - lo) / 2^32
    if (hi < 0) hi <- hi + 2^32
    b <- c(lo %/% 256^(0:3) %% 256, hi %/% 256^(0:3) %% 256)
    writeBin(as.raw(b), con)
  }
  close(con)
  expect_equal(read_npy(c8), c(7, -1, 2^40))

  g <- graph_contiguity(loomtown$zones, type = "zone")
  n <- nrow(loomtown$zones)
  g <- loom_attach(g, "zone", seq_len(n), name = "pred")
  expect_equal(loom_nodes(g)$pred, seq_len(n))
  e <- tempfile(fileext = ".npy")
  cityloom:::.write_npy(matrix(0, n, 2), e)
  g <- loom_attach(g, "zone", e, name = "emb")
  expect_true(all(c("emb_1", "emb_2") %in% names(loom_nodes(g))))
  expect_error(loom_attach(g, "zone", 1:2), "nodes")
})

test_that("gtfs_od_pairs matches graph_gtfs and write_gtfs round-trips", {
  feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                                package = "cityloom"))
  od <- gtfs_od_pairs(feed, date = "2026-03-02", start = "07:00:00",
                      end = "09:00:00", crs = 32735)
  g <- graph_gtfs(feed, date = "2026-03-02", start = "07:00:00",
                  end = "09:00:00", crs = 32735)
  expect_s3_class(od, "sf")
  expect_equal(nrow(od), sum(loom_edges(g)$n_trips))
  expect_true(all(od$travel_time > 0))
  out <- write_gtfs(feed, file.path(tempdir(), "gtfs_roundtrip"))
  back <- read_gtfs(out)
  expect_identical(back$stop_times, feed$stop_times)
  expect_error(write_gtfs(list(a = 1), tempdir()), "stops")
})
