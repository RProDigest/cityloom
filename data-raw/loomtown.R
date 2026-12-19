# Builds the synthetic `loomtown` data and its GTFS feed.
# Run from the package root: Rscript data-raw/loomtown.R
library(sf)
set.seed(20261219)
crs <- 32735
ox <- 600000; oy <- 7100000
P <- function(x, y) c(ox + x, oy + y)

# Streets: 100 m grid plus a diagonal avenue, noded
lines <- list()
for (x in seq(0, 600, 100)) lines[[length(lines) + 1]] <- st_linestring(rbind(P(x, 0), P(x, 500)))
for (y in seq(0, 500, 100)) lines[[length(lines) + 1]] <- st_linestring(rbind(P(0, y), P(600, y)))
diag <- st_linestring(rbind(P(0, 0), P(600, 500)))
lines[[length(lines) + 1]] <- diag
u <- st_union(st_sfc(lines, crs = crs))
seg <- st_cast(st_sfc(u, crs = crs), "LINESTRING")
seg <- seg[as.numeric(st_length(seg)) > 0.5]
cls <- ifelse(lengths(st_covered_by(seg, st_buffer(st_sfc(diag, crs = crs), 0.01))) > 0,
              "avenue", "street")
streets <- st_sf(street_id = sprintf("s%03d", seq_along(seg)), class = cls, geometry = seg)

# Buildings: up to 3 x 3 rectangles per block, kept clear of the avenue
av <- st_buffer(st_sfc(diag, crs = crs), 10)
b <- list(); use <- character(); lev <- integer()
for (bx in seq(0, 500, 100)) for (by in seq(0, 400, 100)) {
  for (i in 0:2) for (j in 0:2) {
    if (runif(1) < 0.15) next
    cx <- bx + 20 + i * 30 + runif(1, -3, 3)
    cy <- by + 20 + j * 30 + runif(1, -3, 3)
    w <- runif(1, 9, 18) / 2; h <- runif(1, 9, 18) / 2
    r <- st_polygon(list(rbind(P(cx - w, cy - h), P(cx + w, cy - h), P(cx + w, cy + h),
                               P(cx - w, cy + h), P(cx - w, cy - h))))
    if (lengths(st_intersects(st_sfc(r, crs = crs), av)) > 0) next
    b[[length(b) + 1]] <- r
    use <- c(use, sample(c("residential", "commercial", "civic"), 1, prob = c(0.75, 0.2, 0.05)))
    lev <- c(lev, sample(1:4, 1, prob = c(0.5, 0.3, 0.15, 0.05)))
  }
}
buildings <- st_sf(building_id = sprintf("b%03d", seq_along(b)), use = use, levels = lev,
                   geometry = st_sfc(b, crs = crs))

# Zones: 3 x 2
z <- list(); zn <- character()
names_z <- c("Riverside", "Market", "Hilltop", "Station", "Old Town", "Parkview")
k <- 0
for (zy in c(0, 250)) for (zx in c(0, 200, 400)) {
  k <- k + 1
  z[[k]] <- st_polygon(list(rbind(P(zx, zy), P(zx + 200, zy), P(zx + 200, zy + 250),
                                  P(zx, zy + 250), P(zx, zy))))
}
zones <- st_sf(zone_id = sprintf("z%d", 1:6), name = names_z,
               population = c(1200L, 800L, 950L, 1500L, 700L, 1100L),
               geometry = st_sfc(z, crs = crs))

# POIs
np <- 40
pois <- st_sf(poi_id = sprintf("p%02d", 1:np),
              category = sample(c("shop", "school", "clinic", "cafe", "park"), np, TRUE,
                                prob = c(0.4, 0.1, 0.1, 0.3, 0.1)),
              geometry = st_sfc(lapply(1:np, function(i) st_point(P(runif(1, 5, 595), runif(1, 5, 495)))),
                                crs = crs))

# Stops: route A along the avenue, route B along y = 300
sa <- lapply(c(0.1, 0.3, 0.5, 0.7, 0.9), function(t) P(600 * t, 500 * t))
sb <- lapply(c(50, 200, 450, 580), function(x) P(x, 300))
stop_xy <- c(sa, sb)
stops <- st_sf(stop_id = sprintf("S%d", seq_along(stop_xy)),
               stop_name = c("Avenue South", "Market Gate", "Central", "Hilltop Road",
                             "Avenue North", "West End", "Library", "Clinic Corner", "East End"),
               geometry = st_sfc(lapply(stop_xy, st_point), crs = crs))

# OD flows: simple gravity model
cz <- st_coordinates(st_centroid(zones))
od <- expand.grid(i = 1:6, j = 1:6)
od <- od[od$i != od$j, ]
d <- sqrt((cz[od$i, 1] - cz[od$j, 1])^2 + (cz[od$i, 2] - cz[od$j, 2])^2)
trips <- round(zones$population[od$i] * zones$population[od$j] / (d^1.2) / 30)
od <- data.frame(from = zones$zone_id[od$i], to = zones$zone_id[od$j], trips = as.integer(trips))

# ASCII-only CRS (the PROJ WKT has a degree sign, which CRAN flags in data)
ascii_crs <- structure(list(input = "EPSG:32735",
                            wkt = iconv(st_crs(crs)$wkt, "UTF-8", "ASCII", sub = "")),
                       class = "crs")
for (nm in c("buildings", "streets", "zones", "pois", "stops")) {
  obj <- get(nm)
  g <- st_geometry(obj)
  attr(g, "crs") <- ascii_crs
  st_geometry(obj) <- g
  assign(nm, obj)
}
loomtown <- list(buildings = buildings, streets = streets, zones = zones, pois = pois,
                 stops = stops, od = od)
save(loomtown, file = "data/loomtown.rda", compress = "xz", version = 2)

# GTFS feed
ll <- st_coordinates(st_transform(stops, 4326))
gdir <- file.path(tempdir(), "loomtown_gtfs"); dir.create(gdir, showWarnings = FALSE)
w <- function(df, f) write.csv(df, file.path(gdir, f), row.names = FALSE, quote = TRUE)
w(data.frame(agency_id = "LT", agency_name = "Loomtown Transit (synthetic)",
             agency_url = "https://example.org", agency_timezone = "Africa/Johannesburg"), "agency.txt")
w(data.frame(stop_id = stops$stop_id, stop_name = stops$stop_name,
             stop_lat = sprintf("%.7f", ll[, 2]), stop_lon = sprintf("%.7f", ll[, 1])), "stops.txt")
w(data.frame(route_id = c("A", "B"), agency_id = "LT", route_short_name = c("A", "B"),
             route_long_name = c("Avenue line", "Crosstown"), route_type = 3L), "routes.txt")
w(data.frame(service_id = c("WK", "WE"), monday = c(1, 0), tuesday = c(1, 0), wednesday = c(1, 0),
             thursday = c(1, 0), friday = c(1, 0), saturday = c(0, 1), sunday = c(0, 1),
             start_date = "20260101", end_date = "20261231"), "calendar.txt")
w(data.frame(service_id = "WK", date = "20260427", exception_type = 2L), "calendar_dates.txt")
fmt <- function(s) sprintf("%02d:%02d:%02d", s %/% 3600, (s %% 3600) %/% 60, s %% 60)
trips <- list(); st <- list(); tid <- 0
mk <- function(route, svc, seq_stops, start, end, every, hop) {
  for (t0 in seq(start, end, by = every)) for (dirn in 0:1) {
    tid <<- tid + 1
    id <- sprintf("%s%s%03d", route, svc, tid)
    ss <- if (dirn == 0) seq_stops else rev(seq_stops)
    trips[[length(trips) + 1]] <<- data.frame(route_id = route, service_id = svc, trip_id = id,
                                              direction_id = dirn)
    tt <- t0 + (seq_along(ss) - 1) * hop
    st[[length(st) + 1]] <<- data.frame(trip_id = id, arrival_time = fmt(tt), departure_time = fmt(tt),
                                        stop_id = ss, stop_sequence = seq_along(ss))
  }
}
mk("A", "WK", c("S1", "S2", "S3", "S4", "S5"), 6 * 3600, 10 * 3600, 600, 120)
mk("B", "WK", c("S6", "S7", "S3", "S8", "S9"), 6 * 3600, 10 * 3600, 1200, 150)
mk("A", "WE", c("S1", "S2", "S3", "S4", "S5"), 8 * 3600, 12 * 3600, 1800, 120)
w(do.call(rbind, trips), "trips.txt")
w(do.call(rbind, st), "stop_times.txt")
dir.create("inst/extdata", showWarnings = FALSE, recursive = TRUE)
zf <- normalizePath("inst/extdata", mustWork = TRUE)
old <- setwd(gdir)
utils::zip(file.path(zf, "loomtown_gtfs.zip"), list.files(), flags = "-q -X")
setwd(old)
cat("buildings", nrow(buildings), "streets", nrow(streets), "\n")
