# Internal helpers -----------------------------------------------------------

.check_sf <- function(x, arg = "x") {
  if (!inherits(x, "sf") && !inherits(x, "sfc")) {
    stop(sprintf("`%s` must be an sf or sfc object.", arg), call. = FALSE)
  }
  if (inherits(x, "sfc")) x <- sf::st_sf(geometry = x)
  if (nrow(x) == 0L) stop(sprintf("`%s` has no rows.", arg), call. = FALSE)
  x
}

.check_planar <- function(x, arg = "x") {
  crs <- sf::st_crs(x)
  if (!is.na(crs) && isTRUE(sf::st_is_longlat(x))) {
    stop(sprintf(paste0("`%s` uses longitude/latitude. Project it first, ",
                        "for example with loom_utm(%s)."), arg, arg),
         call. = FALSE)
  }
  invisible(x)
}

# Representative points for any geometry: points stay, polygons and lines
# get a point guaranteed to lie on them.
.rep_points <- function(x) {
  g <- sf::st_geometry(x)
  gt <- as.character(sf::st_geometry_type(g))
  if (all(gt == "POINT")) return(g)
  out <- g
  not_pt <- gt != "POINT"
  out[not_pt] <- suppressWarnings(sf::st_point_on_surface(g[not_pt]))
  out
}

.coords <- function(pts) {
  m <- sf::st_coordinates(pts)[, 1:2, drop = FALSE]
  colnames(m) <- c("x", "y")
  m
}

.with_seed <- function(seed, code) {
  if (is.null(seed)) return(code)
  has <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (has) old <- get(".Random.seed", envir = globalenv())
  on.exit({
    if (has) assign(".Random.seed", old, envir = globalenv())
    else rm(".Random.seed", envir = globalenv())
  })
  set.seed(seed)
  code
}

.pair_dist <- function(xy, i, j, metric = "euclidean") {
  dx <- xy[i, 1] - xy[j, 1]
  dy <- xy[i, 2] - xy[j, 2]
  if (metric == "manhattan") abs(dx) + abs(dy) else sqrt(dx^2 + dy^2)
}

# Straight-line geometries between two sets of points.
.segments <- function(p_from, p_to, crs) {
  a <- .coords(p_from)
  b <- .coords(p_to)
  if (nrow(a) == 0L) return(sf::st_sfc(crs = crs))
  geoms <- lapply(seq_len(nrow(a)), function(k) {
    sf::st_linestring(rbind(a[k, ], b[k, ]))
  })
  sf::st_sfc(geoms, crs = crs)
}

# Build a homogeneous loom from point indices.
.homogeneous <- function(x, i, j, weight, type, relation, directed = FALSE,
                         extra = NULL, id_col = NULL) {
  x <- .with_ids(x, id_col)
  pts <- .rep_points(x)
  crs <- sf::st_crs(x)
  e <- data.frame(from = x$node_id[i], to = x$node_id[j],
                  weight = as.numeric(weight), stringsAsFactors = FALSE)
  if (!is.null(extra)) e <- cbind(e, extra)
  e <- sf::st_sf(e, geometry = .segments(pts[i], pts[j], crs))
  nodes <- list(x)
  names(nodes) <- type
  edges <- list(e)
  names(edges) <- .relation_key(type, relation, type)
  loom(nodes, edges, directed = directed)
}

.with_ids <- function(x, id_col = NULL) {
  if (!is.null(id_col)) {
    if (!id_col %in% names(x)) {
      stop(sprintf("Column '%s' is not in the data.", id_col), call. = FALSE)
    }
    x$node_id <- as.character(x[[id_col]])
  } else if (!"node_id" %in% names(x)) {
    x$node_id <- as.character(seq_len(nrow(x)))
  } else {
    x$node_id <- as.character(x$node_id)
  }
  if (anyDuplicated(x$node_id)) {
    stop("Node ids must be unique.", call. = FALSE)
  }
  x
}

# Unique undirected pairs (i < j).
.unique_pairs <- function(i, j) {
  a <- pmin(i, j)
  b <- pmax(i, j)
  keep <- a != b & !duplicated(paste(a, b))
  list(i = a[keep], j = b[keep])
}

# k nearest neighbours: returns an n x k index matrix and distance matrix.
.knn <- function(xy_query, xy_ref, k, same = TRUE, metric = "euclidean") {
  nq <- nrow(xy_query)
  nr <- nrow(xy_ref)
  kk <- min(k, nr - as.integer(same))
  if (kk < 1L) stop("Not enough points for k nearest neighbours.", call. = FALSE)
  if (metric == "euclidean" && requireNamespace("dbscan", quietly = TRUE)) {
    if (same) {
      r <- dbscan::kNN(xy_ref, k = kk)
    } else {
      r <- dbscan::kNN(xy_ref, k = kk, query = xy_query)
    }
    return(list(id = r$id, dist = r$dist))
  }
  id <- matrix(NA_integer_, nq, kk)
  dd <- matrix(NA_real_, nq, kk)
  chunk <- max(1L, floor(2e6 / max(nr, 1L)))
  for (s in seq(1L, nq, by = chunk)) {
    rows <- s:min(nq, s + chunk - 1L)
    dx <- outer(xy_query[rows, 1], xy_ref[, 1], "-")
    dy <- outer(xy_query[rows, 2], xy_ref[, 2], "-")
    d <- if (metric == "manhattan") abs(dx) + abs(dy) else sqrt(dx^2 + dy^2)
    d <- matrix(d, nrow = length(rows))
    if (same) d[cbind(seq_along(rows), rows)] <- Inf
    for (r in seq_along(rows)) {
      o <- order(d[r, ])[seq_len(kk)]
      id[rows[r], ] <- o
      dd[rows[r], ] <- d[r, o]
    }
  }
  list(id = id, dist = dd)
}

# Full distance matrix between two point sets.
.dist_matrix <- function(xy_a, xy_b, metric = "euclidean") {
  dx <- outer(xy_a[, 1], xy_b[, 1], "-")
  dy <- outer(xy_a[, 2], xy_b[, 2], "-")
  if (metric == "manhattan") abs(dx) + abs(dy) else sqrt(dx^2 + dy^2)
}

.resolve_metric <- function(metric, network) {
  metric <- match.arg(metric, c("euclidean", "manhattan", "network"))
  if (metric == "network" && is.null(network)) {
    stop("metric = \"network\" needs a `network` of street lines.",
         call. = FALSE)
  }
  metric
}

# Recompute edge weights with the chosen metric.
.reweight <- function(pts, i, j, metric, network) {
  xy <- .coords(pts)
  if (metric != "network") return(.pair_dist(xy, i, j, metric))
  net <- .street_igraph(network)
  snap <- sf::st_nearest_feature(pts, net$nodes)
  u <- sort(unique(c(snap[i], snap[j])))
  dm <- igraph::distances(net$graph, v = u, to = u,
                          weights = igraph::E(net$graph)$weight)
  dm[cbind(match(snap[i], u), match(snap[j], u))]
}

#' Project longitude/latitude data to its local UTM zone
#'
#' Chooses the UTM zone of the data's centre and transforms to it, so that
#' distances and areas are in metres. Projected data is returned unchanged.
#'
#' @param x An `sf` or `sfc` object.
#' @return `x`, projected.
#' @export
#' @examples
#' p <- sf::st_sfc(sf::st_point(c(28.04, -26.20)), crs = 4326)
#' sf::st_crs(loom_utm(p))$epsg
loom_utm <- function(x) {
  if (!isTRUE(sf::st_is_longlat(x))) return(x)
  bb <- sf::st_bbox(sf::st_transform(x, 4326))
  lon <- (bb[["xmin"]] + bb[["xmax"]]) / 2
  lat <- (bb[["ymin"]] + bb[["ymax"]]) / 2
  zone <- floor((lon + 180) / 6) + 1
  epsg <- if (lat >= 0) 32600 + zone else 32700 + zone
  sf::st_transform(x, epsg)
}

# Keep polygons only, without warnings when there is nothing to extract.
.polys <- function(g) {
  gt <- unique(as.character(sf::st_geometry_type(g)))
  if (all(gt %in% c("POLYGON", "MULTIPOLYGON"))) return(g)
  sf::st_collection_extract(g, "POLYGON")
}
