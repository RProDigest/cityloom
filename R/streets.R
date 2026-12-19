# Street networks: primal, dual, network distances ---------------------------

.lines_only <- function(streets) {
  streets <- .check_sf(streets, "streets")
  .check_planar(streets, "streets")
  gt <- as.character(sf::st_geometry_type(streets))
  if (!all(gt %in% c("LINESTRING", "MULTILINESTRING"))) {
    stop("`streets` must hold LINESTRING or MULTILINESTRING geometries.",
         call. = FALSE)
  }
  if (any(gt == "MULTILINESTRING")) {
    streets <- suppressWarnings(sf::st_cast(streets, "LINESTRING"))
  }
  streets
}

# Endpoints of each segment, matched into junction ids with a tolerance.
.endpoints <- function(streets, tolerance = 1e-6) {
  g <- sf::st_geometry(streets)
  cc <- lapply(g, function(l) {
    m <- unclass(l)
    rbind(m[1, 1:2], m[nrow(m), 1:2])
  })
  start <- do.call(rbind, lapply(cc, `[`, 1, ))
  end <- do.call(rbind, lapply(cc, `[`, 2, ))
  all_xy <- rbind(start, end)
  key <- paste(round(all_xy[, 1] / tolerance), round(all_xy[, 2] / tolerance))
  ukey <- unique(key)
  id <- match(key, ukey)
  n <- nrow(start)
  node_xy <- all_xy[!duplicated(key), , drop = FALSE]
  colnames(node_xy) <- c("x", "y")
  list(from = id[seq_len(n)], to = id[n + seq_len(n)], node_xy = node_xy)
}

.street_igraph <- function(streets, tolerance = 1e-6) {
  streets <- .lines_only(streets)
  ep <- .endpoints(streets, tolerance)
  len <- as.numeric(sf::st_length(streets))
  g <- igraph::make_empty_graph(n = nrow(ep$node_xy), directed = FALSE)
  g <- igraph::add_edges(g, rbind(ep$from, ep$to), attr = list(weight = len))
  nodes <- sf::st_as_sf(as.data.frame(ep$node_xy), coords = c(1, 2),
                        crs = sf::st_crs(streets))
  list(graph = g, nodes = nodes, from = ep$from, to = ep$to, length = len)
}

#' Turn street segments into a primal graph
#'
#' Junctions (unique segment end points) become nodes and segments become
#' edges, with their length as `weight`. Segments are expected to be noded,
#' that is, to meet only at their end points.
#'
#' @param streets An `sf` data frame of LINESTRING segments in a projected
#'   CRS.
#' @param directed Logical. If `TRUE`, each segment runs from its first to
#'   its last vertex.
#' @param tolerance Distance within which two end points count as one
#'   junction.
#' @return A `loom` with node type `"junction"` and relation
#'   `"junction|street|junction"`. Segment attributes are kept on the edges.
#' @export
#' @examples
#' g <- streets_to_graph(loomtown$streets)
#' g
streets_to_graph <- function(streets, directed = FALSE, tolerance = 1e-6) {
  streets <- .lines_only(streets)
  ep <- .endpoints(streets, tolerance)
  nodes <- sf::st_as_sf(data.frame(node_id = as.character(seq_len(nrow(ep$node_xy))),
                                   ep$node_xy),
                        coords = c("x", "y"), crs = sf::st_crs(streets),
                        remove = FALSE)
  e <- streets
  e$from <- as.character(ep$from)
  e$to <- as.character(ep$to)
  e$weight <- as.numeric(sf::st_length(streets))
  e <- e[, c("from", "to", "weight", setdiff(names(e), c("from", "to", "weight")))]
  loom(list(junction = nodes), list("junction|street|junction" = e),
       directed = directed)
}

#' Build the dual (line) graph of a street network
#'
#' Street segments become nodes and two segments are linked when they share
#' a junction. Each edge carries the deflection angle between the two
#' segments (0 for straight on, 90 for a right-angle turn), which supports
#' angular, space-syntax style analysis.
#'
#' @inheritParams streets_to_graph
#' @param keep_lines Keep the segment lines as node geometry (`TRUE`) or use
#'   a point on each segment (`FALSE`).
#' @return A `loom` with node type `"segment"` and relation
#'   `"segment|connects|segment"`; edges have `weight` (mean of the two
#'   segment lengths) and `angle` (degrees).
#' @export
#' @examples
#' d <- graph_dual(loomtown$streets)
#' summary(loom_edges(d)$angle)
graph_dual <- function(streets, keep_lines = TRUE, tolerance = 1e-6) {
  streets <- .lines_only(streets)
  streets <- .with_ids(streets)
  ep <- .endpoints(streets, tolerance)
  n <- nrow(streets)
  inc <- data.frame(seg = rep(seq_len(n), 2), node = c(ep$from, ep$to),
                    end = rep(c("start", "end"), each = n))
  inc <- inc[order(inc$node), ]
  pairs <- do.call(rbind, lapply(split(inc, inc$node), function(d) {
    if (nrow(d) < 2L) return(NULL)
    cmb <- utils::combn(nrow(d), 2)
    data.frame(a = d$seg[cmb[1, ]], b = d$seg[cmb[2, ]],
               ea = d$end[cmb[1, ]], eb = d$end[cmb[2, ]],
               node = d$node[1])
  }))
  if (is.null(pairs)) pairs <- data.frame(a = integer(), b = integer(),
                                          ea = character(), eb = character(),
                                          node = integer())
  pairs <- pairs[pairs$a != pairs$b, ]
  dup <- duplicated(paste(pmin(pairs$a, pairs$b), pmax(pairs$a, pairs$b)))
  pairs <- pairs[!dup, ]
  len <- as.numeric(sf::st_length(streets))
  angle <- .deflection(sf::st_geometry(streets), pairs)
  nodes <- streets
  if (!keep_lines) {
    nodes <- sf::st_set_geometry(nodes, .rep_points(nodes))
  }
  pts <- .rep_points(streets)
  e <- data.frame(from = streets$node_id[pairs$a], to = streets$node_id[pairs$b],
                  weight = (len[pairs$a] + len[pairs$b]) / 2, angle = angle,
                  stringsAsFactors = FALSE)
  e <- sf::st_sf(e, geometry = .segments(pts[pairs$a], pts[pairs$b],
                                         sf::st_crs(streets)))
  loom(list(segment = nodes), list("segment|connects|segment" = e))
}

# Deflection angle (degrees) at the shared junction of two segments.
.deflection <- function(geom, pairs) {
  if (nrow(pairs) == 0L) return(numeric())
  away <- function(k, end) {
    m <- unclass(geom[[k]])[, 1:2, drop = FALSE]
    if (end == "start") m[2, ] - m[1, ] else m[nrow(m) - 1L, ] - m[nrow(m), ]
  }
  vapply(seq_len(nrow(pairs)), function(r) {
    u <- away(pairs$a[r], pairs$ea[r])
    v <- away(pairs$b[r], pairs$eb[r])
    cosang <- sum(u * v) / (sqrt(sum(u^2)) * sqrt(sum(v^2)))
    cosang <- max(-1, min(1, cosang))
    180 - acos(cosang) * 180 / pi
  }, numeric(1))
}

#' Network distances between two sets of locations
#'
#' Snaps each location to its nearest street junction and returns
#' shortest-path distances along the street network. The straight-line
#' snapping distance at each end can be added.
#'
#' @param from,to `sf` objects of any geometry type (a point on each feature
#'   is used). `to` defaults to `from`.
#' @param streets Street segments, as in [streets_to_graph()].
#' @param add_snap Add the snapping distances to the network distance.
#' @return A numeric matrix with one row per `from` feature and one column per
#'   `to` feature. Unreachable pairs are `Inf`.
#' @export
#' @examples
#' d <- network_distance_matrix(loomtown$pois[1:5, ], streets = loomtown$streets)
#' round(d)
network_distance_matrix <- function(from, to = from, streets, add_snap = TRUE) {
  from <- .check_sf(from, "from")
  to <- .check_sf(to, "to")
  net <- .street_igraph(streets)
  pf <- .rep_points(from)
  pt <- .rep_points(to)
  sf_ <- sf::st_nearest_feature(pf, net$nodes)
  st_ <- sf::st_nearest_feature(pt, net$nodes)
  uf <- unique(sf_)
  ut <- unique(st_)
  dm <- igraph::distances(net$graph, v = uf, to = ut,
                          weights = igraph::E(net$graph)$weight)
  out <- dm[match(sf_, uf), match(st_, ut), drop = FALSE]
  if (add_snap) {
    df <- as.numeric(sf::st_distance(pf, net$nodes[sf_, ], by_element = TRUE))
    dt <- as.numeric(sf::st_distance(pt, net$nodes[st_, ], by_element = TRUE))
    out <- out + outer(df, dt, "+")
  }
  dimnames(out) <- NULL
  out
}

#' Keep the part of a graph within a cost of a centre
#'
#' Finds the node nearest to `center`, computes shortest-path costs over the
#' graph using an edge column as weight, and keeps nodes whose cost is at
#' most `threshold`, with the edges among them.
#'
#' @param x A `loom`, or street segments (converted with
#'   [streets_to_graph()]).
#' @param center An `sf` or `sfc` point (the first feature is used).
#' @param threshold Maximum cost.
#' @param weight Name of the numeric edge column to use as cost. Edges
#'   without it count as cost 0.
#' @param start_type Node type in which to look for the start node. Defaults
#'   to the first type.
#' @return A `loom`; each node layer gains a `cost` column.
#' @export
#' @examples
#' ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
#' sub <- graph_filter_distance(loomtown$streets, ctr, threshold = 400)
#' sub
graph_filter_distance <- function(x, center, threshold, weight = "weight",
                                  start_type = NULL) {
  if (!is_loom(x)) x <- streets_to_graph(x)
  g <- as.igraph.loom(x, weight = weight, keep_geometry = FALSE)
  start_type <- if (is.null(start_type)) names(x$nodes)[1] else start_type
  cand <- x$nodes[[start_type]]
  center <- sf::st_geometry(center)[1]
  s <- sf::st_nearest_feature(center, .rep_points(cand))
  sv <- paste(start_type, cand$node_id[s], sep = ":")
  w <- igraph::E(g)$weight
  w[is.na(w)] <- 0
  d <- igraph::distances(g, v = sv, weights = w, mode = "out")[1, ]
  keep <- list()
  for (t in names(x$nodes)) {
    vn <- paste(t, x$nodes[[t]]$node_id, sep = ":")
    cost <- unname(d[vn])
    x$nodes[[t]]$cost <- cost
    keep[[t]] <- x$nodes[[t]]$node_id[is.finite(cost) & cost <= threshold]
  }
  loom_subset(x, keep)
}

#' Isochrones: the areas reachable within one or more costs
#'
#' Computes the street network reachable from `center` within each
#' `threshold` and wraps it in a polygon. Shortest paths are computed once,
#' so many thresholds cost little more than one.
#'
#' @param streets Street segments, or a `loom` built by [streets_to_graph()].
#' @param center An `sf` or `sfc` point.
#' @param threshold One or more maximum costs (metres when `weight` is
#'   segment length).
#' @param method `"concave"` (concave hull), `"convex"` (convex hull) or
#'   `"buffer"` (buffer around the reachable streets).
#' @param ratio Concave hull ratio (0 to 1, smaller is tighter), passed to
#'   [sf::st_concave_hull()].
#' @param buffer Buffer width for `method = "buffer"`.
#' @param weight Edge column used as cost.
#' @param fill_holes Remove interior holes (unreached blocks inside the
#'   catchment), so that bands nest cleanly.
#' @param bands If `TRUE`, return non-overlapping rings (each threshold
#'   minus the next smaller one), ready for choropleth maps.
#' @return An `sf` data frame with one polygon per threshold, ordered from
#'   the largest threshold to the smallest, with `threshold`, `method` and
#'   `area`.
#' @export
#' @examples
#' ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
#' iso <- isochrone(loomtown$streets, ctr, threshold = 500)
#' sf::st_area(iso)
#' rings <- isochrone(loomtown$streets, ctr, threshold = c(200, 400, 600),
#'                    method = "buffer", bands = TRUE)
#' rings[, c("threshold", "area")]
isochrone <- function(streets, center, threshold,
                      method = c("concave", "convex", "buffer"),
                      ratio = 0.3, buffer = 25, weight = "weight",
                      fill_holes = TRUE, bands = FALSE) {
  method <- match.arg(method)
  if (!is.numeric(threshold) || !length(threshold) || any(threshold <= 0)) {
    stop("`threshold` must be positive numbers.", call. = FALSE)
  }
  threshold <- sort(unique(threshold), decreasing = TRUE)
  full <- graph_filter_distance(streets, center, max(threshold),
                                weight = weight)
  if (nrow(full$nodes[[1]]) == 0L) {
    stop("Nothing is reachable from `center`.", call. = FALSE)
  }
  crs <- sf::st_crs(full$nodes[[1]])
  polys <- lapply(threshold, function(th) {
    n <- full$nodes[[1]]
    keep <- n$node_id[n$cost <= th]
    if (!length(keep)) return(sf::st_polygon())
    sub <- loom_subset(full, stats::setNames(list(keep), names(full$nodes)[1]))
    e <- sub$edges[[1]]
    n <- sub$nodes[[1]]
    geom <- if (inherits(e, "sf") && nrow(e) > 0L) {
      sf::st_union(c(sf::st_geometry(e), sf::st_geometry(n)))
    } else {
      sf::st_union(sf::st_geometry(n))
    }
    poly <- switch(method,
      concave = sf::st_concave_hull(geom, ratio = ratio),
      convex = sf::st_convex_hull(geom),
      buffer = sf::st_union(sf::st_buffer(geom, buffer)))
    if (method != "buffer" && !inherits(poly, "sfc_POLYGON") &&
        !inherits(poly, "sfc_MULTIPOLYGON")) {
      poly <- sf::st_buffer(poly, buffer)
    }
    if (fill_holes) poly <- .fill_holes(poly)
    poly[[1]]
  })
  geom <- sf::st_sfc(polys, crs = crs)
  if (bands && length(geom) > 1L) {
    for (k in seq_len(length(geom) - 1L)) {
      d <- sf::st_difference(geom[k], geom[k + 1L])
      if (length(d)) geom[k] <- d
    }
  }
  sf::st_sf(threshold = threshold, method = method,
            area = as.numeric(sf::st_area(geom)), geometry = geom)
}

# Drop the interior rings of polygons and multipolygons.
.fill_holes <- function(g) {
  crs <- sf::st_crs(g)
  out <- lapply(g, function(p) {
    if (inherits(p, "POLYGON")) {
      sf::st_polygon(unclass(p)[1])
    } else if (inherits(p, "MULTIPOLYGON")) {
      sf::st_multipolygon(lapply(unclass(p), function(q) q[1]))
    } else {
      p
    }
  })
  sf::st_sfc(out, crs = crs)
}
