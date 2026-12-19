test_that("OD graphs keep flow totals", {
  od <- loomtown$od
  g <- graph_od(od, loomtown$zones, "zone_id", weight = "trips")
  expect_equal(sum(loom_edges(g)$weight), sum(od$trips))
  expect_equal(sum(loom_nodes(g)$outflow), sum(od$trips))
  u <- graph_od(od, loomtown$zones, "zone_id", weight = "trips", directed = FALSE)
  expect_equal(nrow(loom_edges(u)), 15L)
  expect_equal(sum(loom_edges(u)$weight), sum(od$trips))
  t <- graph_od(od, loomtown$zones, "zone_id", weight = "trips", threshold = 50)
  expect_true(all(loom_edges(t)$weight >= 50))
  m <- matrix(0, 6, 6, dimnames = list(loomtown$zones$zone_id, loomtown$zones$zone_id))
  m["z1", "z2"] <- 10; m["z3", "z3"] <- 4
  gm <- graph_od(m, loomtown$zones, "zone_id")
  expect_equal(nrow(loom_edges(gm)), 1L)
  gs <- graph_od(m, loomtown$zones, "zone_id", self_loops = TRUE)
  expect_equal(nrow(loom_edges(gs)), 2L)
  bad <- rbind(od, data.frame(from = "zz", to = "z1", trips = 1L))
  expect_warning(graph_od(bad, loomtown$zones, "zone_id", weight = "trips"), "Dropping")
})

test_that("GTFS feeds become travel summary graphs", {
  path <- system.file("extdata", "loomtown_gtfs.zip", package = "cityloom")
  feed <- read_gtfs(path)
  expect_s3_class(feed, "loom_gtfs")
  all <- graph_gtfs(feed)
  expect_equal(nrow(loom_edges(all)), 16L)
  am <- graph_gtfs(feed, date = "2026-03-02", start = "07:00:00",
                   end = "09:00:00", crs = 32735)
  e <- loom_edges(am)
  ab <- e[e$from == "S1" & e$to == "S2", ]
  expect_equal(ab$travel_time, 120)
  expect_equal(ab$n_trips, 12L)
  expect_equal(ab$headway, 600)
  expect_equal(ab$trips_per_hour, 6)
  expect_equal(e$routes[e$from == "S7" & e$to == "S3"], "B")
  hol <- graph_gtfs(feed, date = "2026-04-27")
  expect_equal(nrow(loom_edges(hol)), 0L)
  we <- graph_gtfs(feed, date = "2026-03-07")
  expect_true(all(loom_edges(we)$routes == "A"))
  expect_true(isTRUE(sf::st_is_longlat(loom_nodes(all))))
  expect_error(read_gtfs(tempfile()), "does not exist")
})

test_that("frequency-based GTFS trips are expanded", {
  d <- file.path(tempdir(), "freq_gtfs")
  dir.create(d, showWarnings = FALSE)
  w <- function(x, f) utils::write.csv(x, file.path(d, f), row.names = FALSE)
  w(data.frame(stop_id = c("A", "B"), stop_name = c("A", "B"),
               stop_lat = c(-26.2, -26.21), stop_lon = c(28.0, 28.01)), "stops.txt")
  w(data.frame(route_id = "R1", route_type = 3), "routes.txt")
  w(data.frame(route_id = "R1", service_id = "S", trip_id = "T1"), "trips.txt")
  w(data.frame(trip_id = "T1", arrival_time = c("00:00:00", "00:05:00"),
               departure_time = c("00:00:00", "00:05:00"), stop_id = c("A", "B"),
               stop_sequence = 1:2), "stop_times.txt")
  w(data.frame(trip_id = "T1", start_time = "07:00:00", end_time = "08:00:00",
               headway_secs = 600), "frequencies.txt")
  g <- graph_gtfs(read_gtfs(d), start = "07:00:00", end = "08:00:00")
  e <- loom_edges(g)
  expect_equal(e$n_trips, 6L)
  expect_equal(e$headway, 600)
  expect_equal(e$travel_time, 300)
  expect_equal(e$routes, "R1")
  unlink(d, recursive = TRUE)
})
