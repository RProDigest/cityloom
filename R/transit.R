# Public transport (GTFS) ----------------------------------------------------

#' Read a GTFS feed
#'
#' Reads the text files of a GTFS feed (a zip file or a folder) into a list
#' of data frames, all columns as character. Only base R is used, so no
#' database or extra package is needed.
#'
#' @param path Path to a GTFS `.zip` file or an unzipped folder.
#' @param files Which files to read (without `.txt`). Missing optional files
#'   are skipped.
#' @return A list of class `loom_gtfs`.
#' @export
#' @examples
#' feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
#'                               package = "cityloom"))
#' names(feed)
read_gtfs <- function(path, files = c("agency", "stops", "routes", "trips",
                                      "stop_times", "calendar",
                                      "calendar_dates", "frequencies")) {
  if (!file.exists(path)) stop("`path` does not exist.", call. = FALSE)
  dir <- path
  if (!dir.exists(path)) {
    dir <- tempfile("gtfs_")
    dir.create(dir)
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    utils::unzip(path, exdir = dir)
    sub <- list.files(dir, pattern = "stops\\.txt$", recursive = TRUE,
                      full.names = TRUE)
    if (length(sub)) dir <- dirname(sub[1])
  }
  out <- list()
  for (f in files) {
    fp <- file.path(dir, paste0(f, ".txt"))
    if (file.exists(fp)) {
      out[[f]] <- utils::read.csv(fp, colClasses = "character",
                                  encoding = "UTF-8", check.names = FALSE,
                                  na.strings = character())
    }
  }
  need <- c("stops", "trips", "stop_times")
  if (!all(need %in% names(out))) {
    stop("The feed must contain stops.txt, trips.txt and stop_times.txt.",
         call. = FALSE)
  }
  class(out) <- c("loom_gtfs", "list")
  out
}

.gtfs_seconds <- function(x) {
  p <- strsplit(x, ":", fixed = TRUE)
  vapply(p, function(v) {
    if (length(v) != 3L) return(NA_real_)
    sum(as.numeric(v) * c(3600, 60, 1))
  }, numeric(1))
}

.active_services <- function(feed, date) {
  date <- as.Date(date)
  d <- format(date, "%Y%m%d")
  wday <- c("sunday", "monday", "tuesday", "wednesday", "thursday",
            "friday", "saturday")[as.POSIXlt(date)$wday + 1L]
  on <- character()
  if (!is.null(feed$calendar)) {
    cal <- feed$calendar
    run <- cal[[wday]] == "1" & cal$start_date <= d & cal$end_date >= d
    on <- cal$service_id[run]
  }
  if (!is.null(feed$calendar_dates)) {
    cd <- feed$calendar_dates[feed$calendar_dates$date == d, ]
    on <- union(on, cd$service_id[cd$exception_type == "1"])
    on <- setdiff(on, cd$service_id[cd$exception_type == "2"])
  }
  on
}

#' Stop-to-stop travel summary graph from GTFS
#'
#' Summarises scheduled services between consecutive stops into a weighted
#' graph: mean in-vehicle travel time, number of trips, mean headway and
#' the routes that serve each link. Frequency-based trips in
#' `frequencies.txt` are expanded into one departure per headway. Services can be limited to one day and a
#' time window, which gives peak or off-peak networks.
#'
#' @param feed A feed from [read_gtfs()], or a path to one.
#' @param date Optional date (`Date` or `"YYYY-MM-DD"`). Only services
#'   running that day are used. If `NULL`, all trips are used.
#' @param start,end Time window as `"HH:MM:SS"`; a link counts when its
#'   departure falls inside it. Times past midnight (`"25:10:00"`) work.
#' @param crs Optional CRS to transform the stops to (for example a UTM
#'   EPSG code). Defaults to WGS 84.
#' @return A directed `loom` with node type `"stop"` and relation
#'   `"stop|ride|stop"`. Edges carry `travel_time` (seconds, the `weight`),
#'   `n_trips`, `headway` (seconds), `trips_per_hour` and `routes`. Nodes
#'   carry `departures`.
#' @export
#' @examples
#' feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
#'                               package = "cityloom"))
#' am <- graph_gtfs(feed, date = "2026-03-02", start = "07:00:00",
#'                  end = "09:00:00", crs = 32735)
#' loom_edges(am)[, c("from", "to", "travel_time", "n_trips", "headway")]
graph_gtfs <- function(feed, date = NULL, start = "00:00:00",
                       end = "48:00:00", crs = NULL) {
  if (is.character(feed)) feed <- read_gtfs(feed)
  L <- .gtfs_links(feed, date, start, end)
  links <- L$links; trips <- L$trips; t0 <- L$t0; t1 <- L$t1
  sf_stops <- .gtfs_stops_sf(feed, crs)
  route_of <- trips$route_id[match(links$base_trip, trips$trip_id)]
  key <- paste(links$from, links$to, sep = "\r")
  window_h <- (t1 - t0) / 3600
  if (nrow(links) > 0L) {
    agg <- lapply(split(seq_len(nrow(links)), key), function(r) {
      dep <- sort(links$dep[r])
      hw <- if (length(dep) > 1L) mean(diff(dep)) else NA_real_
      data.frame(from = links$from[r[1]], to = links$to[r[1]],
                 travel_time = mean(links$tt[r]), n_trips = length(r),
                 headway = hw,
                 routes = paste(sort(unique(route_of[r])), collapse = ","),
                 stringsAsFactors = FALSE)
    })
    e <- do.call(rbind, agg)
  } else {
    e <- data.frame(from = character(), to = character(),
                    travel_time = numeric(), n_trips = integer(),
                    headway = numeric(), routes = character())
  }
  e$weight <- e$travel_time
  e$trips_per_hour <- if (is.finite(window_h) && window_h > 0 && window_h < 48)
    e$n_trips / window_h else rep(NA_real_, nrow(e))
  rownames(e) <- NULL
  e <- e[e$from %in% sf_stops$node_id & e$to %in% sf_stops$node_id, ]
  sf_stops$departures <- as.numeric(table(factor(links$from,
                                                 sf_stops$node_id)))
  if (nrow(e) > 0L) {
    e <- sf::st_sf(e, geometry = .segments(
      sf::st_geometry(sf_stops)[match(e$from, sf_stops$node_id)],
      sf::st_geometry(sf_stops)[match(e$to, sf_stops$node_id)],
      sf::st_crs(sf_stops)))
  }
  loom(list(stop = sf_stops), list("stop|ride|stop" = e), directed = TRUE)
}

# Expand frequency-based trips (frequencies.txt) into one set of links per
# departure, shifting the template trip's times to each start.
.expand_frequencies <- function(links, st, freq) {
  if (is.null(freq) || nrow(freq) == 0L || nrow(links) == 0L) return(links)
  freq <- freq[freq$trip_id %in% links$trip_id, , drop = FALSE]
  if (nrow(freq) == 0L) return(links)
  first_dep <- tapply(st$dep, st$trip_id, min, na.rm = TRUE)
  keep <- links[!links$trip_id %in% freq$trip_id, , drop = FALSE]
  extra <- lapply(seq_len(nrow(freq)), function(k) {
    tid <- freq$trip_id[k]
    base <- links[links$trip_id == tid, , drop = FALSE]
    s0 <- .gtfs_seconds(freq$start_time[k])
    s1 <- .gtfs_seconds(freq$end_time[k])
    hw <- suppressWarnings(as.numeric(freq$headway_secs[k]))
    if (!is.finite(hw) || hw <= 0 || !is.finite(s0) || !is.finite(s1) ||
        s1 <= s0) {
      return(NULL)
    }
    starts <- seq(s0, s1 - 1, by = hw)
    do.call(rbind, lapply(seq_along(starts), function(m) {
      b <- base
      b$dep <- b$dep - first_dep[[tid]] + starts[m]
      b$trip_id <- paste0(tid, "#", m)
      b
    }))
  })
  rbind(keep, do.call(rbind, extra))
}

# Stops as an sf layer (platforms and stops only).
.gtfs_stops_sf <- function(feed, crs = NULL) {
  stops <- feed$stops
  if ("location_type" %in% names(stops)) {
    stops <- stops[stops$location_type %in% c("", "0"), ]
  }
  out <- sf::st_as_sf(
    data.frame(node_id = stops$stop_id,
               stop_name = if ("stop_name" %in% names(stops)) stops$stop_name
                           else NA_character_,
               lon = as.numeric(stops$stop_lon), lat = as.numeric(stops$stop_lat),
               stringsAsFactors = FALSE),
    coords = c("lon", "lat"), crs = 4326)
  if (!is.null(crs)) out <- sf::st_transform(out, crs)
  out
}

# Consecutive stop pairs of every scheduled trip within a day and window.
.gtfs_links <- function(feed, date, start, end) {
  trips <- feed$trips
  if (!is.null(date)) {
    svc <- .active_services(feed, date)
    trips <- trips[trips$service_id %in% svc, ]
  }
  st <- feed$stop_times
  st <- st[st$trip_id %in% trips$trip_id, ]
  st$seq <- as.integer(st$stop_sequence)
  st <- st[order(st$trip_id, st$seq), ]
  st$arr <- .gtfs_seconds(st$arrival_time)
  st$dep <- .gtfs_seconds(st$departure_time)
  st$dep[is.na(st$dep)] <- st$arr[is.na(st$dep)]
  st$arr[is.na(st$arr)] <- st$dep[is.na(st$arr)]
  n <- nrow(st)
  t0 <- .gtfs_seconds(start)
  t1 <- .gtfs_seconds(end)
  if (n < 2L) {
    links <- data.frame(from = character(), to = character(),
                        trip_id = character(), tt = numeric(), dep = numeric(),
                        base_trip = character())
  } else {
    same <- st$trip_id[-1] == st$trip_id[-n]
    links <- data.frame(from = st$stop_id[-n][same], to = st$stop_id[-1][same],
                        trip_id = st$trip_id[-n][same],
                        tt = (st$arr[-1] - st$dep[-n])[same],
                        dep = st$dep[-n][same], stringsAsFactors = FALSE)
    links$base_trip <- links$trip_id
    links <- .expand_frequencies(links, st, feed$frequencies)
    links <- links[links$dep >= t0 & links$dep < t1, ]
  }
  list(links = links, trips = trips, t0 = t0, t1 = t1)
}

.hms <- function(s) {
  s <- round(s)
  sprintf("%02d:%02d:%02d", s %/% 3600, (s %% 3600) %/% 60, s %% 60)
}

#' Trip-level origin-destination pairs from GTFS
#'
#' Lists every scheduled hop between consecutive stops: one row per trip
#' and stop pair, with departure and arrival times, in-vehicle time and the
#' route. Frequency-based trips are expanded. This is the disaggregated
#' table behind [graph_gtfs()], useful for timetable analysis, time-expanded
#' graphs or custom aggregations.
#'
#' @inheritParams graph_gtfs
#' @param geometry Return an `sf` table with a straight line per hop.
#' @return A data frame (or `sf`) with `from`, `to`, `trip_id`, `route_id`,
#'   `departure`, `arrival` (`"HH:MM:SS"`), `departure_s` (seconds after
#'   midnight) and `travel_time` (seconds).
#' @export
#' @examples
#' feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
#'                               package = "cityloom"))
#' od <- gtfs_od_pairs(feed, date = "2026-03-02", start = "07:00:00",
#'                     end = "08:00:00", geometry = FALSE)
#' head(od)
gtfs_od_pairs <- function(feed, date = NULL, start = "00:00:00",
                          end = "48:00:00", crs = NULL, geometry = TRUE) {
  if (is.character(feed)) feed <- read_gtfs(feed)
  L <- .gtfs_links(feed, date, start, end)
  k <- L$links
  out <- data.frame(from = k$from, to = k$to, trip_id = k$trip_id,
                    route_id = L$trips$route_id[match(k$base_trip,
                                                      L$trips$trip_id)],
                    departure = .hms(k$dep), arrival = .hms(k$dep + k$tt),
                    departure_s = k$dep, travel_time = k$tt,
                    stringsAsFactors = FALSE)
  out <- out[order(out$departure_s, out$trip_id), ]
  rownames(out) <- NULL
  if (!geometry) return(out)
  s <- .gtfs_stops_sf(feed, crs)
  out <- out[out$from %in% s$node_id & out$to %in% s$node_id, ]
  sf::st_sf(out, geometry = .segments(
    sf::st_geometry(s)[match(out$from, s$node_id)],
    sf::st_geometry(s)[match(out$to, s$node_id)], sf::st_crs(s)))
}

#' Write a GTFS feed
#'
#' Writes the tables of a feed (as returned by [read_gtfs()], possibly
#' filtered or edited) as GTFS text files, into a folder or a `.zip` file.
#'
#' @param feed A named list of data frames, such as a `loom_gtfs`.
#' @param path Output folder, or a path ending in `.zip`. Writing a zip
#'   needs a zip program (see [utils::zip()]).
#' @return `path`, invisibly.
#' @export
#' @examples
#' feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
#'                               package = "cityloom"))
#' out <- write_gtfs(feed, file.path(tempdir(), "loomtown_copy"))
#' list.files(out)
#' identical(read_gtfs(out)$stops, feed$stops)
write_gtfs <- function(feed, path) {
  if (!is.list(feed) || is.null(names(feed)) ||
      !all(c("stops", "trips", "stop_times") %in% names(feed))) {
    stop("`feed` must be a named list with stops, trips and stop_times.",
         call. = FALSE)
  }
  to_zip <- grepl("\\.zip$", path, ignore.case = TRUE)
  dir <- if (to_zip) tempfile("gtfs_out_") else path
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  for (nm in names(feed)) {
    utils::write.csv(feed[[nm]], file.path(dir, paste0(nm, ".txt")),
                     row.names = FALSE, na = "", fileEncoding = "UTF-8")
  }
  if (to_zip) {
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    files <- list.files(dir)
    target <- normalizePath(path, mustWork = FALSE)
    old <- setwd(dir)
    on.exit(setwd(old), add = TRUE)
    status <- utils::zip(target, files, flags = "-q")
    if (!identical(as.integer(status), 0L)) {
      stop("Could not write the zip file; write to a folder instead.",
           call. = FALSE)
    }
  }
  invisible(path)
}
