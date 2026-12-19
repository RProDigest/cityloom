# Origin-destination flows ---------------------------------------------------

#' Origin-destination flow graph
#'
#' Turns flows between zones (commuting, migration, bike share, mobile
#' network OD estimates) into a spatial graph. Flows can come as an edge list
#' or a square matrix.
#'
#' @param od A data frame edge list, or a square matrix/data frame whose
#'   row and column names are zone ids (or, unnamed, in the order of
#'   `zones`).
#' @param zones An `sf` data frame of zones (polygons or points).
#' @param zone_id Column in `zones` with unique ids.
#' @param from,to Origin and destination columns of an edge list.
#' @param weight Flow column(s) of an edge list. The first is the canonical
#'   `weight`.
#' @param threshold Keep flows at or above this value (applied after
#'   reciprocal flows are summed when `directed = FALSE`). By default flows
#'   must be greater than zero.
#' @param directed Keep direction (`TRUE`) or sum reciprocal flows.
#' @param self_loops Keep flows within a zone.
#' @param geometry Draw straight lines between zone points.
#' @return A `loom` with node type `"zone"` and relation `"zone|flow|zone"`.
#'   Nodes gain `outflow`, `inflow` and `net_flow` columns.
#' @export
#' @examples
#' g <- graph_od(loomtown$od, loomtown$zones, zone_id = "zone_id",
#'               weight = "trips", threshold = 20)
#' g
graph_od <- function(od, zones, zone_id, from = "from", to = "to",
                     weight = "weight", threshold = NULL, directed = TRUE,
                     self_loops = FALSE, geometry = TRUE) {
  zones <- .check_sf(zones, "zones")
  if (!zone_id %in% names(zones)) {
    stop(sprintf("Column '%s' is not in `zones`.", zone_id), call. = FALSE)
  }
  zones <- .with_ids(zones, zone_id)
  ids <- zones$node_id
  is_matrix <- is.matrix(od) ||
    (is.data.frame(od) && !all(c(from, to) %in% names(od)) &&
       nrow(od) == ncol(od))
  if (is_matrix) {
    m <- as.matrix(od)
    if (nrow(m) != ncol(m)) stop("An OD matrix must be square.", call. = FALSE)
    rn <- if (is.null(rownames(m))) ids else rownames(m)
    cn <- if (is.null(colnames(m))) ids else colnames(m)
    nz <- which(!is.na(m), arr.ind = TRUE)
    e <- data.frame(from = rn[nz[, 1]], to = cn[nz[, 2]], weight = m[nz],
                    stringsAsFactors = FALSE)
    weight <- "weight"
  } else {
    if (!all(c(from, to, weight) %in% names(od))) {
      stop("`od` must have the `from`, `to` and `weight` columns.",
           call. = FALSE)
    }
    e <- data.frame(from = as.character(od[[from]]),
                    to = as.character(od[[to]]), stringsAsFactors = FALSE)
    for (w in weight) e[[w]] <- as.numeric(od[[w]])
    if (weight[1] != "weight") e$weight <- e[[weight[1]]]
  }
  unknown <- setdiff(unique(c(e$from, e$to)), ids)
  if (length(unknown)) {
    warning(sprintf("Dropping flows for %d zone id(s) not in `zones`.",
                    length(unknown)), call. = FALSE)
    e <- e[e$from %in% ids & e$to %in% ids, ]
  }
  if (!self_loops) e <- e[e$from != e$to, ]
  wcols <- unique(c("weight", weight))
  if (!directed) {
    a <- pmin(e$from, e$to)
    b <- pmax(e$from, e$to)
    e <- stats::aggregate(e[wcols], by = list(from = a, to = b), FUN = sum)
  } else {
    e <- stats::aggregate(e[wcols], by = list(from = e$from, to = e$to),
                          FUN = sum)
  }
  e <- if (is.null(threshold)) e[e$weight > 0, ] else e[e$weight >= threshold, ]
  e <- e[order(-e$weight), ]
  zones$outflow <- as.numeric(tapply(e$weight, factor(e$from, ids), sum))
  zones$inflow <- as.numeric(tapply(e$weight, factor(e$to, ids), sum))
  zones$outflow[is.na(zones$outflow)] <- 0
  zones$inflow[is.na(zones$inflow)] <- 0
  if (!directed) {
    tot <- zones$outflow + zones$inflow
    zones$outflow <- tot
    zones$inflow <- tot
  }
  zones$net_flow <- zones$inflow - zones$outflow
  if (geometry && nrow(e) > 0L) {
    pts <- .rep_points(zones)
    e <- sf::st_sf(e, geometry = .segments(pts[match(e$from, ids)],
                                           pts[match(e$to, ids)],
                                           sf::st_crs(zones)))
  }
  rownames(e) <- NULL
  loom(list(zone = zones), list("zone|flow|zone" = e), directed = directed)
}
