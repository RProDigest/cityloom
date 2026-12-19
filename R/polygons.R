# Contiguity, containment and cross-layer bridges ------------------------------

#' Polygon contiguity graph
#'
#' Links polygons that touch. Queen contiguity counts any shared boundary
#' point; rook contiguity needs a shared boundary line. Each edge records the
#' length of the shared boundary, which can weight the graph or filter weak
#' contacts with `min_shared`.
#'
#' @param x An `sf` data frame of POLYGON or MULTIPOLYGON features in a
#'   projected CRS.
#' @param rule `"queen"` or `"rook"`.
#' @param min_shared Minimum shared boundary length for an edge to be kept.
#' @param group_col Optional column; only polygons in the same group are
#'   linked.
#' @inheritParams proximity
#' @return A `loom` with relation `"<type>|touches|<type>"`; edges carry
#'   `weight` (distance between representative points) and `shared_length`.
#' @export
#' @examples
#' g <- graph_contiguity(loomtown$zones, rule = "rook")
#' g
graph_contiguity <- function(x, rule = c("queen", "rook"), min_shared = 0,
                             group_col = NULL, type = "node", id_col = NULL) {
  x <- .check_sf(x)
  .check_planar(x)
  rule <- match.arg(rule)
  gt <- as.character(sf::st_geometry_type(x))
  if (!all(gt %in% c("POLYGON", "MULTIPOLYGON"))) {
    stop("graph_contiguity() needs polygons.", call. = FALSE)
  }
  pattern <- if (rule == "queen") "F***T****" else "F***1****"
  rel <- sf::st_relate(x, x, pattern = pattern, sparse = TRUE)
  i <- rep(seq_along(rel), lengths(rel))
  j <- unlist(rel)
  keep <- i < j
  i <- i[keep]; j <- j[keep]
  if (!is.null(group_col)) {
    same <- x[[group_col]][i] == x[[group_col]][j]
    i <- i[same]; j <- j[same]
  }
  shared <- .shared_length(sf::st_geometry(x), i, j)
  ok <- shared >= min_shared
  if (rule == "rook") ok <- ok & shared > 0
  i <- i[ok]; j <- j[ok]; shared <- shared[ok]
  pts <- .rep_points(x)
  w <- .pair_dist(.coords(pts), i, j)
  .homogeneous(x, i, j, w, type, "touches",
               extra = data.frame(shared_length = shared), id_col = id_col)
}

.shared_length <- function(geom, i, j) {
  if (length(i) == 0L) return(numeric())
  b <- sf::st_boundary(geom)
  vapply(seq_along(i), function(k) {
    g <- suppressWarnings(sf::st_intersection(b[[i[k]]], b[[j[k]]]))
    if (sf::st_is_empty(g)) return(0)
    sum(as.numeric(sf::st_length(sf::st_sfc(g))))
  }, numeric(1))
}

#' Containment graph between zones and features
#'
#' Links each zone polygon to the features that satisfy a spatial predicate
#' with it, for example buildings covered by a neighbourhood or stops within
#' a ward.
#'
#' @param zones An `sf` data frame of polygons.
#' @param features An `sf` data frame of any geometry type.
#' @param predicate A spatial predicate, given from the feature's side:
#'   `"covered_by"` (default), `"within"`, `"intersects"`. A point on each
#'   feature is tested when `use_points = TRUE`.
#' @param use_points Test a point on each feature instead of its full
#'   geometry, so each feature falls in at most one zone in a partition.
#' @param zone_type,feature_type Node type names.
#' @param zone_id,feature_id Optional id columns.
#' @return A directed `loom` with relation
#'   `"<zone_type>|contains|<feature_type>"`.
#' @export
#' @examples
#' g <- graph_containment(loomtown$zones, loomtown$buildings,
#'                        zone_type = "zone", feature_type = "building")
#' g
graph_containment <- function(zones, features, predicate = "covered_by",
                              use_points = TRUE, zone_type = "zone",
                              feature_type = "feature", zone_id = NULL,
                              feature_id = NULL) {
  zones <- .check_sf(zones, "zones")
  features <- .check_sf(features, "features")
  .check_planar(zones, "zones")
  pred <- switch(predicate,
    covered_by = sf::st_covered_by, within = sf::st_within,
    intersects = sf::st_intersects,
    stop("`predicate` must be \"covered_by\", \"within\" or \"intersects\".",
         call. = FALSE))
  fg <- if (use_points) .rep_points(features) else sf::st_geometry(features)
  hit <- pred(fg, zones)
  j <- rep(seq_along(hit), lengths(hit))
  i <- unlist(hit)
  zp <- .rep_points(zones)
  fp <- .rep_points(features)
  w <- as.numeric(sf::st_distance(zp[i], fp[j], by_element = TRUE))
  .bipartite(zones, features, i, j, w, zone_type, feature_type, "contains",
             id_col = zone_id) |>
    .fix_target_ids(features, feature_id, feature_type)
}

.fix_target_ids <- function(g, features, feature_id, feature_type) {
  if (is.null(feature_id)) return(g)
  new <- as.character(features[[feature_id]])
  r <- grep(paste0("\\|", feature_type, "$"), names(g$edges))
  old <- g$nodes[[feature_type]]$node_id
  for (k in r) g$edges[[k]]$to <- new[match(g$edges[[k]]$to, old)]
  g$nodes[[feature_type]]$node_id <- new
  g
}

#' Bridge node layers with proximity edges
#'
#' Links every ordered pair of node layers (or the pairs you choose) with
#' directed `"is_nearby"` edges, using k nearest neighbours or a fixed
#' radius. This is the usual way to tie points of interest, stops,
#' buildings and street segments into one heterogeneous graph.
#'
#' @param layers A named list of `sf` data frames, or a `loom` whose node
#'   layers are used (its existing relations are kept).
#' @param method `"knn"` or `"radius"`.
#' @param k Neighbours per source feature when `method = "knn"`.
#' @param radius Distance for `method = "radius"`.
#' @param source_types,target_types Which types to link from and to. Default:
#'   all types; a type is never bridged to itself.
#' @param relation Relation name for the new edges.
#' @return A `loom`.
#' @export
#' @examples
#' g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 2)
#' g
bridge_layers <- function(layers, method = c("knn", "radius"), k = 1,
                          radius = NULL, source_types = NULL,
                          target_types = NULL, relation = "is_nearby") {
  method <- match.arg(method)
  if (method == "radius" && is.null(radius)) {
    stop("method = \"radius\" needs `radius`.", call. = FALSE)
  }
  base <- if (is_loom(layers)) layers else loom(layers)
  types <- names(base$nodes)
  source_types <- if (is.null(source_types)) types else source_types
  target_types <- if (is.null(target_types)) types else target_types
  edges <- base$edges
  for (s in source_types) for (t in target_types) {
    if (s == t) next
    a <- base$nodes[[s]]
    b <- base$nodes[[t]]
    pa <- .rep_points(a)
    pb <- .rep_points(b)
    if (method == "knn") {
      r <- .knn(.coords(pa), .coords(pb), k, same = FALSE)
      i <- rep(seq_len(nrow(a)), ncol(r$id))
      j <- as.vector(r$id)
      w <- as.vector(r$dist)
    } else {
      sp <- sf::st_is_within_distance(pa, pb, dist = radius)
      i <- rep(seq_along(sp), lengths(sp))
      j <- unlist(sp)
      w <- .pair_dist(rbind(.coords(pa), .coords(pb)), i, nrow(a) + j)
    }
    e <- sf::st_sf(data.frame(from = a$node_id[i], to = b$node_id[j],
                              weight = w, stringsAsFactors = FALSE),
                   geometry = .segments(pa[i], pb[j], sf::st_crs(a)))
    edges[[.relation_key(s, relation, t)]] <- e
  }
  loom(base$nodes, edges, directed = TRUE)
}
