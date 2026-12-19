# Conversion -----------------------------------------------------------------

#' Convert a loom to igraph
#'
#' Every node becomes a vertex named `"<type>:<node_id>"` with `node_type`,
#' `node_id`, `x`, `y` and its attributes; every edge keeps its relation and
#' attributes. Geometries can be kept as WKT so that [loom_from_igraph()]
#' rebuilds the exact `sf` layers.
#'
#' @param x A `loom`.
#' @param weight Edge column copied to the igraph `weight` attribute.
#' @param keep_geometry Store node and edge geometries as WKT attributes.
#' @param directed Override the graph's direction. By default a graph whose
#'   relations are all between two node types, or that is flagged directed,
#'   becomes a directed igraph.
#' @param ... Unused.
#' @return An `igraph` object.
#' @exportS3Method igraph::as.igraph
#' @examples
#' g <- igraph::as.igraph(graph_delaunay(loomtown$pois))
#' igraph::components(g)$no
as.igraph.loom <- function(x, weight = "weight", keep_geometry = TRUE,
                           directed = NULL, ...) {
  if (is.null(directed)) directed <- isTRUE(attr(x, "directed"))
  vdf <- do.call(rbind, lapply(names(x$nodes), function(t) {
    n <- x$nodes[[t]]
    xy <- .coords(.rep_points(n))
    d <- data.frame(name = paste(t, n$node_id, sep = ":"), node_type = t,
                    node_id = n$node_id, x = xy[, 1], y = xy[, 2],
                    stringsAsFactors = FALSE)
    if (keep_geometry) d$wkt <- sf::st_as_text(sf::st_geometry(n), digits = 15)
    d
  }))
  attrs <- lapply(names(x$nodes), function(t) {
    a <- sf::st_drop_geometry(x$nodes[[t]])
    a[, setdiff(names(a), c("node_id", "x", "y", "node_type", "name", "wkt")),
      drop = FALSE]
  })
  cols <- unique(unlist(lapply(attrs, names)))
  for (cl in cols) {
    vals <- unlist(lapply(attrs, function(a) {
      if (cl %in% names(a)) {
        v <- a[[cl]]
        if (is.factor(v)) as.character(v) else v
      } else rep(NA, nrow(a))
    }))
    vdf[[cl]] <- vals
  }
  elist <- lapply(names(x$edges), function(r) {
    p <- .split_relation(r)
    e <- x$edges[[r]]
    d <- data.frame(from = paste(p[1], e$from, sep = ":"),
                    to = paste(p[3], e$to, sep = ":"), relation = rep(r, nrow(e)),
                    stringsAsFactors = FALSE)
    if (keep_geometry && inherits(e, "sf")) {
      d$wkt <- sf::st_as_text(sf::st_geometry(e), digits = 15)
    }
    a <- as.data.frame(if (inherits(e, "sf")) sf::st_drop_geometry(e) else e)
    a <- a[, setdiff(names(a), c("from", "to", "relation", "wkt")), drop = FALSE]
    for (cl in names(a)) {
      d[[cl]] <- if (is.factor(a[[cl]])) as.character(a[[cl]]) else a[[cl]]
    }
    d
  })
  ecols <- unique(unlist(lapply(elist, names)))
  elist <- lapply(elist, function(d) {
    for (cl in setdiff(ecols, names(d))) d[[cl]] <- rep(NA, nrow(d))
    d[, ecols, drop = FALSE]
  })
  edf <- if (length(elist)) do.call(rbind, elist) else
    data.frame(from = character(), to = character(), relation = character())
  if (weight %in% names(edf)) edf$weight <- as.numeric(edf[[weight]])
  igraph::graph_from_data_frame(edf, directed = directed, vertices = vdf)
}

#' Rebuild a loom from igraph
#'
#' Inverse of [as.igraph.loom()]. Needs the vertex attributes `node_type` and
#' `node_id`, and either `wkt` or `x`/`y` for geometry. Edges need a
#' `relation` attribute (otherwise all edges get the relation `"edge"`).
#'
#' @param g An `igraph` object.
#' @param crs CRS of the geometries.
#' @return A `loom`.
#' @export
#' @examples
#' g0 <- graph_contiguity(loomtown$zones)
#' g1 <- loom_from_igraph(igraph::as.igraph(g0), crs = sf::st_crs(g0$nodes[[1]]))
#' g1
loom_from_igraph <- function(g, crs = sf::NA_crs_) {
  v <- igraph::as_data_frame(g, what = "vertices")
  if (!"node_type" %in% names(v)) v$node_type <- "node"
  if (!"node_id" %in% names(v)) v$node_id <- if (!is.null(v$name)) v$name else
    as.character(seq_len(nrow(v)))
  geom <- if ("wkt" %in% names(v)) {
    sf::st_as_sfc(v$wkt, crs = crs)
  } else if (all(c("x", "y") %in% names(v))) {
    sf::st_as_sfc(lapply(seq_len(nrow(v)), function(k) {
      sf::st_point(c(v$x[k], v$y[k]))
    }), crs = crs)
  } else {
    stop("Vertices need `wkt` or `x` and `y` attributes.", call. = FALSE)
  }
  vname <- if (!is.null(v$name)) v$name else as.character(seq_len(nrow(v)))
  nodes <- list()
  for (t in unique(v$node_type)) {
    r <- v$node_type == t
    a <- v[r, setdiff(names(v), c("name", "node_type", "wkt", "x", "y")), drop = FALSE]
    nodes[[t]] <- sf::st_sf(a, geometry = geom[r])
  }
  e <- igraph::as_data_frame(g, what = "edges")
  if (!"relation" %in% names(e)) {
    e$relation <- vapply(seq_len(nrow(e)), function(k) {
      .relation_key(v$node_type[match(e$from[k], vname)], "edge",
                    v$node_type[match(e$to[k], vname)])
    }, character(1))
  }
  edges <- list()
  for (r in unique(e$relation)) {
    d <- e[e$relation == r, , drop = FALSE]
    d$from <- v$node_id[match(d$from, vname)]
    d$to <- v$node_id[match(d$to, vname)]
    cols <- setdiff(names(d), c("relation", "wkt"))
    out <- d[, cols, drop = FALSE]
    if ("wkt" %in% names(d) && !anyNA(d$wkt)) {
      out <- sf::st_sf(out, geometry = sf::st_as_sfc(d$wkt, crs = crs))
    }
    rownames(out) <- NULL
    edges[[r]] <- out
  }
  loom(nodes, edges, directed = igraph::is_directed(g))
}

#' Convert a loom to a tidygraph
#'
#' @param x A `loom`.
#' @param ... Passed to [as.igraph.loom()].
#' @return A `tbl_graph`.
#' @exportS3Method tidygraph::as_tbl_graph
#' @examples
#' if (requireNamespace("tidygraph", quietly = TRUE)) {
#'   tidygraph::as_tbl_graph(graph_knn(loomtown$pois, k = 3))
#' }
as_tbl_graph.loom <- function(x, ...) {
  if (!requireNamespace("tidygraph", quietly = TRUE)) {
    stop("Install 'tidygraph' to use this conversion.", call. = FALSE)
  }
  tidygraph::as_tbl_graph(as.igraph.loom(x, ...))
}

#' Convert a relation to an spdep neighbour list
#'
#' Turns one same-type relation into an object of class `nb`, the neighbour
#' list format of 'spdep' and 'sfdep', so the graph can feed spatial
#' autocorrelation tests and spatial regression. No extra package is needed
#' to build it.
#'
#' @param x A `loom`.
#' @param relation Relation key or unique name. Must link a type to itself.
#' @param symmetric Make the neighbour list symmetric.
#' @return An `nb` object in node order.
#' @export
#' @examples
#' nb <- as_nb(graph_contiguity(loomtown$zones), "touches")
#' summary(lengths(nb))
as_nb <- function(x, relation = NULL, symmetric = TRUE) {
  stopifnot(is_loom(x))
  key <- if (is.null(relation)) names(x$edges)[1] else .match_relation(x, relation)
  p <- .split_relation(key)
  if (p[1] != p[3]) {
    stop("as_nb() needs a relation between nodes of one type.", call. = FALSE)
  }
  ids <- x$nodes[[p[1]]]$node_id
  e <- x$edges[[key]]
  i <- match(e$from, ids)
  j <- match(e$to, ids)
  if (symmetric) {
    i2 <- c(i, j); j <- c(j, i); i <- i2
  }
  nb <- lapply(seq_along(ids), function(k) {
    v <- sort(unique(j[i == k & j != k]))
    if (length(v) == 0L) 0L else as.integer(v)
  })
  structure(nb, class = "nb", region.id = ids, call = match.call(),
            type = p[2], sym = symmetric)
}
