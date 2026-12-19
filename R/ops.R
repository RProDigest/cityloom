# Graph operations and plotting ----------------------------------------------

#' Clip a loom to an area
#'
#' Keeps nodes whose representative point lies in `area`, and the edges
#' among them. With `keep_neighbours = TRUE`, nodes one edge outside the
#' area are kept too, which avoids cutting edges at the boundary.
#'
#' @param x A `loom`.
#' @param area An `sf` or `sfc` polygon.
#' @param keep_neighbours Keep first-order neighbours outside the area.
#' @return A `loom`.
#' @export
#' @examples
#' g <- graph_delaunay(loomtown$buildings)
#' area <- loomtown$zones[1, ]
#' clip_loom(g, area)
clip_loom <- function(x, area, keep_neighbours = FALSE) {
  stopifnot(is_loom(x))
  area <- sf::st_union(sf::st_geometry(area))
  keep <- lapply(x$nodes, function(n) {
    inside <- lengths(sf::st_intersects(.rep_points(n), area)) > 0
    n$node_id[inside]
  })
  if (keep_neighbours) {
    extra <- lapply(names(x$nodes), function(t) character())
    names(extra) <- names(x$nodes)
    for (r in names(x$edges)) {
      p <- .split_relation(r)
      e <- x$edges[[r]]
      a <- e$from %in% keep[[p[1]]]
      b <- e$to %in% keep[[p[3]]]
      extra[[p[3]]] <- c(extra[[p[3]]], e$to[a & !b])
      extra[[p[1]]] <- c(extra[[p[1]]], e$from[b & !a])
    }
    for (t in names(keep)) keep[[t]] <- unique(c(keep[[t]], extra[[t]]))
  }
  loom_subset(x, keep)
}

#' Keep the largest connected component
#'
#' Treats all relations as undirected and keeps the nodes (of every type) in
#' the largest connected component.
#'
#' @param x A `loom`.
#' @return A `loom`.
#' @export
#' @examples
#' g <- graph_radius(loomtown$pois, radius = 120)
#' largest_component(g)
largest_component <- function(x) {
  stopifnot(is_loom(x))
  g <- as.igraph.loom(x, keep_geometry = FALSE, directed = FALSE)
  cmp <- igraph::components(g)
  big <- which.max(cmp$csize)
  vn <- names(cmp$membership)[cmp$membership == big]
  vt <- igraph::vertex_attr(g, "node_type", vn)
  vid <- igraph::vertex_attr(g, "node_id", vn)
  keep <- lapply(names(x$nodes), function(t) vid[vt == t])
  names(keep) <- names(x$nodes)
  loom_subset(x, keep)
}

#' Plot a loom
#'
#' Draws node layers and relations with base graphics, one colour per node
#' type (Okabe-Ito palette) and grey edges.
#'
#' @param x A `loom`.
#' @param types Node types to draw. Default: all.
#' @param relations Relations to draw (keys or unique names). Default: all.
#' @param col Optional named vector of colours per node type.
#' @param edge_col Edge colour.
#' @param legend Draw a legend.
#' @param ... Passed to [plot()] for the first layer.
#' @return `x`, invisibly.
#' @export
#' @examples
#' plot(graph_morphology(loomtown$buildings, loomtown$streets))
plot.loom <- function(x, types = NULL, relations = NULL, col = NULL,
                      edge_col = "grey55", legend = TRUE, ...) {
  types <- if (is.null(types)) names(x$nodes) else types
  rels <- if (is.null(relations)) names(x$edges) else
    vapply(relations, function(r) .match_relation(x, r), character(1))
  pal <- c("#E69F00", "#0072B2", "#009E73", "#CC79A7", "#56B4E9",
           "#D55E00", "#F0E442", "#000000")
  if (is.null(col)) col <- stats::setNames(rep_len(pal, length(types)), types)
  all_geom <- do.call(c, lapply(types, function(t) {
    sf::st_geometry(x$nodes[[t]])
  }))
  plot(sf::st_as_sfc(sf::st_bbox(all_geom)), border = NA, ...)
  for (t in types) {
    g <- sf::st_geometry(x$nodes[[t]])
    gt <- as.character(sf::st_geometry_type(g))[1]
    if (gt %in% c("POLYGON", "MULTIPOLYGON")) {
      plot(g, col = grDevices::adjustcolor(col[[t]], 0.35), border = col[[t]],
           lwd = 0.5, add = TRUE)
    } else if (gt %in% c("LINESTRING", "MULTILINESTRING")) {
      plot(g, col = col[[t]], lwd = 1.5, add = TRUE)
    }
  }
  for (r in rels) {
    e <- x$edges[[r]]
    if (inherits(e, "sf") && nrow(e) > 0L) {
      plot(sf::st_geometry(e), col = edge_col, lwd = 0.6, add = TRUE)
    }
  }
  for (t in types) {
    plot(.rep_points(x$nodes[[t]]), pch = 16, cex = 0.5, col = col[[t]],
         add = TRUE)
  }
  if (legend) {
    graphics::legend("topright", legend = types, col = col[types], pch = 16,
                     bty = "n", cex = 0.8)
  }
  invisible(x)
}
