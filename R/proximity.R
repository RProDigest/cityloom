# Proximity graphs -------------------------------------------------------------

#' Proximity graphs
#'
#' Build a homogeneous graph over the features of one layer. Polygons and
#' lines are represented by a point on their surface.
#'
#' * `graph_knn()` links each feature to its `k` nearest neighbours.
#' * `graph_delaunay()` uses the Delaunay triangulation.
#' * `graph_gabriel()` keeps Delaunay edges whose diametral circle holds no
#'   other point.
#' * `graph_rng()` gives the relative neighbourhood graph.
#' * `graph_beta_skeleton()` generalises both: `beta = 1` is Gabriel,
#'   `beta = 2` is the relative neighbourhood graph (lune-based, `beta >= 1`).
#' * `graph_emst()` gives the Euclidean minimum spanning tree.
#' * `graph_radius()` links all pairs within `radius` (a Gilbert disc graph).
#' * `graph_waxman()` links pairs at random with probability
#'   `beta * exp(-d / r0)`; call [set.seed()] first for a reproducible graph.
#'
#' Topology is always found in the plane. The `metric` sets the edge
#' `weight`: straight-line (`"euclidean"`), city-block (`"manhattan"`) or
#' shortest path along `network` (`"network"`). For `graph_knn()` and
#' `graph_radius()` the metric also decides which neighbours qualify.
#'
#' @param x An `sf` data frame (points, lines or polygons) in a projected CRS.
#' @param k Number of neighbours.
#' @param radius Distance threshold.
#' @param beta For `graph_beta_skeleton()`, the lune parameter (>= 1). For
#'   `graph_waxman()`, the overall link probability (0 to 1].
#' @param r0 Distance-decay range for `graph_waxman()`.
#' @param metric `"euclidean"`, `"manhattan"` or `"network"`.
#' @param network Street segments, needed when `metric = "network"`.
#' @param target Optional second `sf` layer. When given, `graph_knn()` and
#'   `graph_radius()` link each feature of `x` to features of `target`,
#'   returning a heterogeneous directed graph.
#' @param mutual For `graph_knn()`, keep only pairs that are in each other's
#'   `k` nearest neighbours.
#' @param type Node type name.
#' @param target_type Node type name for `target`.
#' @param id_col Optional column holding unique node ids.
#'
#' @return A `loom`. Edges carry `weight` (distance); `graph_knn()` also adds
#'   the neighbour `rank`.
#' @name proximity
#' @examples
#' g <- graph_knn(loomtown$pois, k = 4)
#' g
#' graph_gabriel(loomtown$pois)
#' graph_beta_skeleton(loomtown$pois, beta = 1.5)
#' set.seed(1)
#' graph_waxman(loomtown$pois, beta = 0.6, r0 = 150)
#' graph_knn(loomtown$pois, k = 1, target = loomtown$stops,
#'           type = "poi", target_type = "stop")
NULL

#' @rdname proximity
#' @export
graph_knn <- function(x, k = 5, metric = c("euclidean", "manhattan", "network"),
                      network = NULL, target = NULL, mutual = FALSE,
                      type = "node", target_type = "target", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  metric <- .resolve_metric(metric, network)
  pts <- .rep_points(x)
  if (!is.null(target)) {
    target <- .check_sf(target, "target")
    tp <- .rep_points(target)
    if (metric == "network") {
      dm <- network_distance_matrix(x, target, streets = network)
      kk <- min(k, ncol(dm))
      id <- t(apply(dm, 1, function(r) order(r)[seq_len(kk)]))
      if (kk == 1L) id <- matrix(id, ncol = 1)
      dd <- matrix(dm[cbind(rep(seq_len(nrow(dm)), kk), as.vector(id))],
                   ncol = kk)
    } else {
      r <- .knn(.coords(pts), .coords(tp), k, same = FALSE, metric = metric)
      id <- r$id
      dd <- r$dist
    }
    i <- rep(seq_len(nrow(x)), ncol(id))
    j <- as.vector(id)
    w <- as.vector(dd)
    rank <- rep(seq_len(ncol(id)), each = nrow(x))
    return(.bipartite(x, target, i, j, w, type, target_type, "knn",
                      extra = data.frame(rank = rank), id_col = id_col))
  }
  if (metric == "network") {
    dm <- network_distance_matrix(x, streets = network)
    diag(dm) <- Inf
    kk <- min(k, nrow(x) - 1L)
    id <- t(apply(dm, 1, function(r) order(r)[seq_len(kk)]))
    if (kk == 1L) id <- matrix(id, ncol = 1)
    dd <- matrix(dm[cbind(rep(seq_len(nrow(dm)), kk), as.vector(id))],
                 ncol = kk)
  } else {
    r <- .knn(.coords(pts), .coords(pts), k, same = TRUE, metric = metric)
    id <- r$id
    dd <- r$dist
  }
  i <- rep(seq_len(nrow(x)), ncol(id))
  j <- as.vector(id)
  w <- as.vector(dd)
  rank <- rep(seq_len(ncol(id)), each = nrow(x))
  key <- paste(pmin(i, j), pmax(i, j))
  if (mutual) {
    keep <- key %in% key[duplicated(key)]
    i <- i[keep]; j <- j[keep]; w <- w[keep]; rank <- rank[keep]
    key <- key[keep]
  }
  first <- !duplicated(key)
  a <- pmin(i, j)[first]
  b <- pmax(i, j)[first]
  .homogeneous(x, a, b, w[first], type, "knn",
               extra = data.frame(rank = rank[first]), id_col = id_col)
}

.bipartite <- function(x, target, i, j, w, type, target_type, relation,
                       extra = NULL, id_col = NULL) {
  if (type == target_type) {
    stop("`type` and `target_type` must differ.", call. = FALSE)
  }
  x <- .with_ids(x, id_col)
  target <- .with_ids(target)
  pf <- .rep_points(x)
  pt <- .rep_points(target)
  e <- data.frame(from = x$node_id[i], to = target$node_id[j],
                  weight = as.numeric(w), stringsAsFactors = FALSE)
  if (!is.null(extra)) e <- cbind(e, extra)
  e <- sf::st_sf(e, geometry = .segments(pf[i], pt[j], sf::st_crs(x)))
  nodes <- list(x, target)
  names(nodes) <- c(type, target_type)
  edges <- list(e)
  names(edges) <- .relation_key(type, relation, target_type)
  loom(nodes, edges, directed = TRUE)
}

# Delaunay edges as point index pairs.
.delaunay_pairs <- function(xy, crs) {
  n <- nrow(xy)
  if (n < 2L) return(list(i = integer(), j = integer()))
  if (n == 2L) return(list(i = 1L, j = 2L))
  key <- paste(xy[, 1], xy[, 2])
  first <- match(key, key)
  uidx <- which(!duplicated(key))
  mp <- sf::st_multipoint(xy[uidx, , drop = FALSE])
  tri <- sf::st_triangulate(sf::st_sfc(mp, crs = crs))
  tri <- sf::st_collection_extract(tri, "POLYGON")
  if (length(tri) == 0L) {
    o <- order(xy[uidx, 1], xy[uidx, 2])
    return(list(i = uidx[o[-length(o)]], j = uidx[o[-1]]))
  }
  ukey <- key[uidx]
  ij <- do.call(rbind, lapply(tri, function(p) {
    m <- unclass(p)[[1]][1:3, 1:2, drop = FALSE]
    v <- uidx[match(paste(m[, 1], m[, 2]), ukey)]
    rbind(c(v[1], v[2]), c(v[2], v[3]), c(v[3], v[1]))
  }))
  ij <- ij[stats::complete.cases(ij), , drop = FALSE]
  p <- .unique_pairs(ij[, 1], ij[, 2])
  # duplicated input points: link each copy to its first occurrence
  dup <- which(first != seq_len(n))
  list(i = c(p$i, first[dup]), j = c(p$j, dup))
}

.proximity_from_pairs <- function(x, pairs, metric, network, type, relation,
                                  id_col) {
  pts <- .rep_points(x)
  w <- .reweight(pts, pairs$i, pairs$j, metric, network)
  .homogeneous(x, pairs$i, pairs$j, w, type, relation, id_col = id_col)
}

#' @rdname proximity
#' @export
graph_delaunay <- function(x, metric = c("euclidean", "manhattan", "network"),
                           network = NULL, type = "node", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  metric <- .resolve_metric(metric, network)
  xy <- .coords(.rep_points(x))
  pairs <- .delaunay_pairs(xy, sf::st_crs(x))
  .proximity_from_pairs(x, pairs, metric, network, type, "delaunay", id_col)
}

#' @rdname proximity
#' @export
graph_beta_skeleton <- function(x, beta = 1,
                                metric = c("euclidean", "manhattan", "network"),
                                network = NULL, type = "node", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  if (!is.numeric(beta) || length(beta) != 1L || beta < 1) {
    stop("`beta` must be a single number >= 1.", call. = FALSE)
  }
  metric <- .resolve_metric(metric, network)
  xy <- .coords(.rep_points(x))
  pairs <- .delaunay_pairs(xy, sf::st_crs(x))
  keep <- .lune_empty(xy, pairs$i, pairs$j, beta)
  pairs <- list(i = pairs$i[keep], j = pairs$j[keep])
  rel <- if (beta == 1) "gabriel" else if (beta == 2) "rng" else "beta_skeleton"
  .proximity_from_pairs(x, pairs, metric, network, type, rel, id_col)
}

#' @rdname proximity
#' @export
graph_gabriel <- function(x, metric = c("euclidean", "manhattan", "network"),
                          network = NULL, type = "node", id_col = NULL) {
  graph_beta_skeleton(x, beta = 1, metric = metric, network = network,
                      type = type, id_col = id_col)
}

#' @rdname proximity
#' @export
graph_rng <- function(x, metric = c("euclidean", "manhattan", "network"),
                      network = NULL, type = "node", id_col = NULL) {
  graph_beta_skeleton(x, beta = 2, metric = metric, network = network,
                      type = type, id_col = id_col)
}

# TRUE where the beta-lune of edge (i, j) contains no other point.
.lune_empty <- function(xy, i, j, beta) {
  n <- nrow(xy)
  vapply(seq_along(i), function(e) {
    p <- xy[i[e], ]
    q <- xy[j[e], ]
    d <- sqrt(sum((p - q)^2))
    if (d == 0) return(TRUE)
    r <- beta * d / 2
    c1 <- (1 - beta / 2) * p + (beta / 2) * q
    c2 <- (beta / 2) * p + (1 - beta / 2) * q
    lo <- pmin(c1, c2) - r
    hi <- pmax(c1, c2) + r
    cand <- which(xy[, 1] > lo[1] & xy[, 1] < hi[1] &
                    xy[, 2] > lo[2] & xy[, 2] < hi[2])
    cand <- setdiff(cand, c(i[e], j[e]))
    if (length(cand) == 0L) return(TRUE)
    d1 <- sqrt((xy[cand, 1] - c1[1])^2 + (xy[cand, 2] - c1[2])^2)
    d2 <- sqrt((xy[cand, 1] - c2[1])^2 + (xy[cand, 2] - c2[2])^2)
    tol <- 1e-9 * d
    !any(d1 < r - tol & d2 < r - tol)
  }, logical(1))
}

#' @rdname proximity
#' @export
graph_emst <- function(x, metric = c("euclidean", "manhattan", "network"),
                       network = NULL, type = "node", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  metric <- .resolve_metric(metric, network)
  xy <- .coords(.rep_points(x))
  pairs <- .delaunay_pairs(xy, sf::st_crs(x))
  w <- .pair_dist(xy, pairs$i, pairs$j)
  g <- igraph::make_empty_graph(nrow(xy), directed = FALSE)
  g <- igraph::add_edges(g, rbind(pairs$i, pairs$j), attr = list(weight = w))
  t <- igraph::mst(g, weights = igraph::E(g)$weight)
  el <- igraph::as_edgelist(t, names = FALSE)
  .proximity_from_pairs(x, list(i = el[, 1], j = el[, 2]), metric, network,
                        type, "emst", id_col)
}

#' @rdname proximity
#' @export
graph_radius <- function(x, radius, metric = c("euclidean", "manhattan", "network"),
                         network = NULL, target = NULL, type = "node",
                         target_type = "target", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  metric <- .resolve_metric(metric, network)
  pts <- .rep_points(x)
  if (!is.null(target)) {
    target <- .check_sf(target, "target")
    tp <- .rep_points(target)
    if (metric == "network") {
      dm <- network_distance_matrix(x, target, streets = network)
      hit <- which(dm <= radius, arr.ind = TRUE)
      w <- dm[hit]
    } else {
      dm <- .dist_matrix(.coords(pts), .coords(tp), metric)
      hit <- which(dm <= radius, arr.ind = TRUE)
      w <- dm[hit]
    }
    return(.bipartite(x, target, hit[, 1], hit[, 2], w, type, target_type,
                      "within", id_col = id_col))
  }
  if (metric == "network") {
    dm <- network_distance_matrix(x, streets = network)
    hit <- which(dm <= radius & upper.tri(dm), arr.ind = TRUE)
    i <- hit[, 1]; j <- hit[, 2]; w <- dm[hit]
  } else {
    # city-block distance is never shorter than straight-line distance, so
    # a Euclidean search with the same radius finds every candidate
    sp <- sf::st_is_within_distance(pts, pts, dist = radius)
    i <- rep(seq_along(sp), lengths(sp))
    j <- unlist(sp)
    keep <- i < j
    i <- i[keep]; j <- j[keep]
    w <- .pair_dist(.coords(pts), i, j, metric)
    ok <- w <= radius
    i <- i[ok]; j <- j[ok]; w <- w[ok]
  }
  .homogeneous(x, i, j, w, type, "within", id_col = id_col)
}

#' @rdname proximity
#' @export
graph_waxman <- function(x, beta, r0,
                         metric = c("euclidean", "manhattan", "network"),
                         network = NULL, type = "node", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  if (beta <= 0 || beta > 1) stop("`beta` must be in (0, 1].", call. = FALSE)
  if (r0 <= 0) stop("`r0` must be positive.", call. = FALSE)
  metric <- .resolve_metric(metric, network)
  pts <- .rep_points(x)
  dm <- if (metric == "network") {
    network_distance_matrix(x, streets = network)
  } else {
    .dist_matrix(.coords(pts), .coords(pts), metric)
  }
  ut <- which(upper.tri(dm), arr.ind = TRUE)
  d <- dm[ut]
  p <- beta * exp(-d / r0)
  u <- stats::runif(length(p))
  keep <- u < p
  .homogeneous(x, ut[keep, 1], ut[keep, 2], d[keep], type, "waxman",
               extra = data.frame(probability = p[keep]), id_col = id_col)
}
