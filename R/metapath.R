# Metapaths --------------------------------------------------------------------

.adjacency <- function(x, rel, attr = NULL, reverse = FALSE) {
  p <- .split_relation(rel)
  e <- x$edges[[rel]]
  src <- x$nodes[[p[1]]]$node_id
  dst <- x$nodes[[p[3]]]$node_id
  i <- match(e$from, src)
  j <- match(e$to, dst)
  v <- if (is.null(attr)) rep(1, length(i)) else as.numeric(e[[attr]])
  if (!is.null(attr) && is.null(e[[attr]])) {
    stop(sprintf("Relation '%s' has no column '%s'.", rel, attr), call. = FALSE)
  }
  same <- p[1] == p[3]
  if (same && !isTRUE(attr(x, "directed"))) {
    i2 <- c(i, j); j <- c(j, i); i <- i2; v <- c(v, v)
  }
  m <- Matrix::sparseMatrix(i = i, j = j, x = v,
                            dims = c(length(src), length(dst)))
  if (reverse) Matrix::t(m) else m
}

.resolve_step <- function(x, step) {
  if (length(step) == 3L) {
    key <- paste(step, collapse = "|")
    if (key %in% names(x$edges)) return(list(rel = key, reverse = FALSE,
                                             src = step[1], dst = step[3]))
    rkey <- paste(step[3], step[2], step[1], sep = "|")
    if (rkey %in% names(x$edges)) return(list(rel = rkey, reverse = TRUE,
                                              src = step[1], dst = step[3]))
    stop(sprintf("No relation '%s' (or its reverse) in the graph.", key),
         call. = FALSE)
  }
  key <- .match_relation(x, step)
  p <- .split_relation(key)
  list(rel = key, reverse = FALSE, src = p[1], dst = p[3])
}

#' Add metapath edges
#'
#' Composes a sequence of relations into new edges between the first and last
#' node types, for example
#' `poi -> is_nearby -> movement -> connects -> movement -> is_nearby -> poi`.
#' Typed sparse adjacency matrices are multiplied, so the result is exact:
#' each new edge records how many distinct walks link the pair (`n_paths`)
#' and, if `edge_attr` is given, the total or mean of that attribute summed
#' along the walks.
#'
#' @param x A `loom`.
#' @param sequence A list of steps. Each step is a relation key, a unique
#'   relation name, or a `c(src, rel, dst)` triple; a triple whose reverse
#'   is stored is walked backwards.
#' @param name Name of the new relation. Defaults to `"metapath"`.
#' @param edge_attr Optional numeric edge column (present on every step) to
#'   accumulate along walks, such as `"weight"`.
#' @param agg `"mean"` (mean over walks of the summed attribute) or `"sum"`
#'   (total over all walks).
#' @param drop_self Drop edges from a node to itself when the path starts
#'   and ends on the same type.
#' @return The `loom` with the new relation added. Edges carry `weight`
#'   (`n_paths`, or the aggregated attribute when `edge_attr` is given) and
#'   straight-line geometry.
#' @export
#' @examples
#' g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 1,
#'                    source_types = "poi", target_types = "stop")
#' g <- add_metapath(g, list(c("poi", "is_nearby", "stop"),
#'                           c("stop", "is_nearby", "poi")),
#'                   name = "shares_stop")
#' g
add_metapath <- function(x, sequence, name = "metapath", edge_attr = NULL,
                         agg = c("mean", "sum"), drop_self = TRUE) {
  stopifnot(is_loom(x))
  agg <- match.arg(agg)
  if (length(sequence) < 2L) {
    stop("A metapath needs at least two steps.", call. = FALSE)
  }
  steps <- lapply(sequence, function(s) .resolve_step(x, s))
  for (k in seq_along(steps)[-1]) {
    if (steps[[k]]$src != steps[[k - 1]]$dst) {
      stop(sprintf("Step %d starts at '%s' but step %d ends at '%s'.",
                   k, steps[[k]]$src, k - 1, steps[[k - 1]]$dst),
           call. = FALSE)
    }
  }
  C <- .adjacency(x, steps[[1]]$rel, reverse = steps[[1]]$reverse)
  S <- if (!is.null(edge_attr)) {
    .adjacency(x, steps[[1]]$rel, edge_attr, steps[[1]]$reverse)
  } else NULL
  for (k in seq_along(steps)[-1]) {
    A <- .adjacency(x, steps[[k]]$rel, reverse = steps[[k]]$reverse)
    if (!is.null(edge_attr)) {
      W <- .adjacency(x, steps[[k]]$rel, edge_attr, steps[[k]]$reverse)
      S <- S %*% A + C %*% W
    }
    C <- C %*% A
  }
  src_t <- steps[[1]]$src
  dst_t <- steps[[length(steps)]]$dst
  C <- methods::as(C, "TsparseMatrix")
  i <- C@i + 1L
  j <- C@j + 1L
  np <- C@x
  keep <- np > 0
  if (drop_self && src_t == dst_t) keep <- keep & i != j
  if (src_t == dst_t && !isTRUE(attr(x, "directed"))) keep <- keep & i < j
  i <- i[keep]; j <- j[keep]; np <- np[keep]
  e <- data.frame(from = x$nodes[[src_t]]$node_id[i],
                  to = x$nodes[[dst_t]]$node_id[j],
                  n_paths = np, stringsAsFactors = FALSE)
  if (!is.null(edge_attr)) {
    tot <- as.numeric(S[cbind(i, j)])
    e[[edge_attr]] <- if (agg == "mean") tot / np else tot
    e$weight <- e[[edge_attr]]
  } else {
    e$weight <- np
  }
  pa <- .rep_points(x$nodes[[src_t]])
  pb <- .rep_points(x$nodes[[dst_t]])
  e <- sf::st_sf(e, geometry = .segments(pa[i], pb[j], sf::st_crs(pa)))
  x$edges[[.relation_key(src_t, name, dst_t)]] <- e
  x
}

#' Add edges between nodes reachable within a cost band
#'
#' Links nodes of one type when the shortest path between them, through the
#' chosen relations, costs between `min_threshold` and `threshold`. Use it
#' for "within 15 minutes by transit" or "within 800 m along streets"
#' relations.
#'
#' @param x A `loom`.
#' @param endpoint_type Node type to link.
#' @param threshold Maximum cost.
#' @param weight Edge column used as cost.
#' @param min_threshold Minimum cost.
#' @param relations Relations that may be traversed: keys, or relation
#'   names (a name selects every relation that carries it). Default: all.
#' @param name Name of the new relation.
#' @return The `loom` with relation `"<type>|<name>|<type>"`; edges carry the
#'   path cost as `weight`.
#' @export
#' @examples
#' g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 1)
#' g <- weave(g, graph_delaunay(loomtown$stops, type = "stop"))
#' g <- add_metapath_by_cost(g, "poi", threshold = 300)
#' loom_relations(g)
add_metapath_by_cost <- function(x, endpoint_type, threshold, weight = "weight",
                                 min_threshold = 0, relations = NULL,
                                 name = "reachable") {
  stopifnot(is_loom(x))
  sub <- x
  if (!is.null(relations)) {
    keys <- unique(unlist(lapply(relations, function(r) {
      if (r %in% names(x$edges)) return(r)
      hit <- names(x$edges)[vapply(strsplit(names(x$edges), "|", fixed = TRUE),
                                   function(p) r == p[2], logical(1))]
      if (!length(hit)) stop(sprintf("No relation matches '%s'.", r), call. = FALSE)
      hit
    })))
    sub$edges <- x$edges[keys]
  }
  g <- as.igraph.loom(sub, weight = weight, keep_geometry = FALSE,
                      directed = FALSE)
  w <- igraph::E(g)$weight
  if (is.null(w)) w <- rep(1, igraph::ecount(g))
  w[is.na(w)] <- 0
  ids <- x$nodes[[endpoint_type]]$node_id
  vn <- paste(endpoint_type, ids, sep = ":")
  dm <- igraph::distances(g, v = vn, to = vn, weights = w)
  hit <- which(dm >= min_threshold & dm <= threshold & upper.tri(dm),
               arr.ind = TRUE)
  e <- data.frame(from = ids[hit[, 1]], to = ids[hit[, 2]], weight = dm[hit],
                  stringsAsFactors = FALSE)
  pts <- .rep_points(x$nodes[[endpoint_type]])
  e <- sf::st_sf(e, geometry = .segments(pts[hit[, 1]], pts[hit[, 2]],
                                         sf::st_crs(pts)))
  x$edges[[.relation_key(endpoint_type, name, endpoint_type)]] <- e
  x
}
