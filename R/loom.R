#' Create a heterogeneous spatial graph
#'
#' A `loom` holds typed node layers and typed relations in one object. Each
#' node layer is an `sf` data frame with a character `node_id` column. Each
#' relation is a data frame (usually `sf` with LINESTRING geometry) with
#' `from` and `to` columns that refer to `node_id` values in its source and
#' target node layers. Relations are named `"source|relation|target"`, for
#' example `"place|faces|movement"`.
#'
#' A graph with a single node layer and a single relation is homogeneous;
#' every graph builder in the package returns a `loom`, so homogeneous and
#' heterogeneous graphs share one set of tools.
#'
#' @param nodes A named list of `sf` data frames, one per node type.
#' @param edges A named list of data frames, one per relation, named
#'   `"source|relation|target"`. Each needs `from` and `to` columns.
#' @param directed Logical. Whether relations are read as directed when the
#'   graph is converted or traversed. Relations between two different node
#'   types are always stored in one direction.
#'
#' @return An object of class `loom`.
#' @seealso [loom_nodes()], [loom_edges()], [weave()],
#'   [as.igraph.loom()], [loom_tensors()].
#' @export
#' @examples
#' pts <- sf::st_as_sf(data.frame(x = c(0, 1, 2), y = c(0, 1, 0)),
#'                     coords = c("x", "y"), crs = 32735)
#' e <- data.frame(from = c("1", "2"), to = c("2", "3"))
#' g <- loom(list(stop = pts), list("stop|link|stop" = e))
#' g
loom <- function(nodes, edges = list(), directed = FALSE) {
  if (inherits(nodes, "sf")) nodes <- list(node = nodes)
  if (!is.list(nodes) || length(nodes) == 0L || is.null(names(nodes)) ||
      any(names(nodes) == "")) {
    stop("`nodes` must be a named list of sf data frames.", call. = FALSE)
  }
  nodes <- lapply(names(nodes), function(nm) .prepare_nodes(nodes[[nm]], nm))
  names(nodes) <- vapply(nodes, attr, character(1), "loom_type")
  nodes <- lapply(nodes, function(n) {
    attr(n, "loom_type") <- NULL
    n
  })
  if (length(edges) > 0L && (is.null(names(edges)) || any(names(edges) == ""))) {
    stop("`edges` must be a named list; names look like \"src|rel|dst\".",
         call. = FALSE)
  }
  for (nm in names(edges)) {
    parts <- .split_relation(nm)
    if (!all(parts[c(1, 3)] %in% names(nodes))) {
      stop(sprintf("Relation '%s' refers to a node type that is not in `nodes`.",
                   nm), call. = FALSE)
    }
    e <- edges[[nm]]
    if (!all(c("from", "to") %in% names(e))) {
      stop(sprintf("Relation '%s' needs `from` and `to` columns.", nm),
           call. = FALSE)
    }
    e$from <- as.character(e$from)
    e$to <- as.character(e$to)
    bad_from <- !e$from %in% nodes[[parts[1]]]$node_id
    bad_to <- !e$to %in% nodes[[parts[3]]]$node_id
    if (any(bad_from) || any(bad_to)) {
      stop(sprintf("Relation '%s' has %d edge(s) whose ends are not node ids.",
                   nm, sum(bad_from | bad_to)), call. = FALSE)
    }
    rownames(e) <- NULL
    edges[[nm]] <- e
  }
  structure(list(nodes = nodes, edges = edges),
            directed = isTRUE(directed), class = "loom")
}

#' Test whether an object is a loom
#' @param x Any object.
#' @return `TRUE` or `FALSE`.
#' @export
#' @examples
#' is_loom(1)
is_loom <- function(x) inherits(x, "loom")

.prepare_nodes <- function(x, type) {
  if (!inherits(x, "sf")) {
    stop(sprintf("Node layer '%s' must be an sf data frame.", type),
         call. = FALSE)
  }
  if (!"node_id" %in% names(x)) {
    x$node_id <- as.character(seq_len(nrow(x)))
  } else {
    x$node_id <- as.character(x$node_id)
  }
  if (anyDuplicated(x$node_id)) {
    stop(sprintf("Node layer '%s' has duplicated node_id values.", type),
         call. = FALSE)
  }
  rownames(x) <- NULL
  attr(x, "loom_type") <- type
  x
}

.split_relation <- function(name) {
  parts <- strsplit(name, "|", fixed = TRUE)[[1]]
  if (length(parts) != 3L) {
    stop(sprintf("Relation name '%s' must look like \"src|rel|dst\".", name),
         call. = FALSE)
  }
  parts
}

.relation_key <- function(src, rel, dst) paste(src, rel, dst, sep = "|")

#' Access node layers and relations of a loom
#'
#' @param x A `loom`.
#' @param type A node type. If `NULL` and the graph has one node type, that
#'   layer is returned; otherwise the whole list.
#' @param relation A relation name or a unique part of one (for example
#'   `"faces"`). If `NULL` and the graph has one relation, it is returned;
#'   otherwise the whole list.
#' @return An `sf` data frame, a data frame, or a named list of them.
#' @name loom_access
#' @examples
#' g <- graph_delaunay(loomtown$pois)
#' loom_types(g)
#' loom_relations(g)
#' head(loom_edges(g))
NULL

#' @rdname loom_access
#' @export
loom_nodes <- function(x, type = NULL) {
  stopifnot(is_loom(x))
  if (is.null(type)) {
    if (length(x$nodes) == 1L) return(x$nodes[[1L]])
    return(x$nodes)
  }
  if (!type %in% names(x$nodes)) {
    stop(sprintf("No node type '%s'. Types: %s", type,
                 paste(names(x$nodes), collapse = ", ")), call. = FALSE)
  }
  x$nodes[[type]]
}

#' @rdname loom_access
#' @export
loom_edges <- function(x, relation = NULL) {
  stopifnot(is_loom(x))
  if (is.null(relation)) {
    if (length(x$edges) == 1L) return(x$edges[[1L]])
    return(x$edges)
  }
  x$edges[[.match_relation(x, relation)]]
}

.match_relation <- function(x, relation) {
  nms <- names(x$edges)
  if (relation %in% nms) return(relation)
  hit <- nms[vapply(strsplit(nms, "|", fixed = TRUE),
                    function(p) relation %in% p, logical(1))]
  if (length(hit) == 1L) return(hit)
  if (length(hit) == 0L) {
    stop(sprintf("No relation matches '%s'. Relations: %s", relation,
                 paste(nms, collapse = ", ")), call. = FALSE)
  }
  stop(sprintf("'%s' matches several relations: %s", relation,
               paste(hit, collapse = ", ")), call. = FALSE)
}

#' @rdname loom_access
#' @export
loom_types <- function(x) {
  stopifnot(is_loom(x))
  names(x$nodes)
}

#' @rdname loom_access
#' @export
loom_relations <- function(x) {
  stopifnot(is_loom(x))
  if (length(x$edges) == 0L) {
    return(data.frame(relation = character(), source = character(),
                      name = character(), target = character(),
                      n_edges = integer()))
  }
  p <- do.call(rbind, lapply(names(x$edges), .split_relation))
  data.frame(relation = names(x$edges), source = p[, 1], name = p[, 2],
             target = p[, 3],
             n_edges = vapply(x$edges, nrow, integer(1)),
             row.names = NULL, stringsAsFactors = FALSE)
}

#' @export
print.loom <- function(x, ...) {
  crs <- sf::st_crs(x$nodes[[1L]])
  het <- length(x$nodes) > 1L || length(x$edges) > 1L
  cat(sprintf("<loom> %s %s spatial graph\n",
              if (het) "heterogeneous" else "homogeneous",
              if (isTRUE(attr(x, "directed"))) "directed" else "undirected"))
  cat(sprintf("CRS: %s\n", if (is.na(crs)) "none" else crs$input))
  cat("Node types:\n")
  for (nm in names(x$nodes)) {
    g <- unique(as.character(sf::st_geometry_type(x$nodes[[nm]])))
    cat(sprintf("  %-14s %7d nodes  (%s)\n", nm, nrow(x$nodes[[nm]]),
                paste(g, collapse = ", ")))
  }
  cat("Relations:\n")
  if (length(x$edges) == 0L) cat("  (none)\n")
  for (nm in names(x$edges)) {
    cat(sprintf("  %-34s %7d edges\n", nm, nrow(x$edges[[nm]])))
  }
  invisible(x)
}

#' @export
summary.loom <- function(object, ...) {
  rel <- loom_relations(object)
  types <- data.frame(type = names(object$nodes),
                      n_nodes = vapply(object$nodes, nrow, integer(1)),
                      row.names = NULL)
  if (nrow(rel) > 0L) {
    rel$mean_degree <- vapply(seq_len(nrow(rel)), function(i) {
      n <- nrow(object$nodes[[rel$source[i]]])
      if (rel$source[i] == rel$target[i] && !isTRUE(attr(object, "directed"))) {
        2 * rel$n_edges[i] / max(n, 1)
      } else {
        rel$n_edges[i] / max(n, 1)
      }
    }, numeric(1))
  }
  structure(list(types = types, relations = rel), class = "summary.loom")
}

#' @export
print.summary.loom <- function(x, ...) {
  cat("Node types\n")
  print(x$types, row.names = FALSE)
  cat("\nRelations\n")
  print(x$relations, row.names = FALSE)
  invisible(x)
}

#' Weave graphs and layers into one heterogeneous graph
#'
#' Combines several `loom` objects (and optionally extra node layers) into
#' one. Node types with the same name are merged; their `node_id` values must
#' not collide unless the layers are identical. Relations with the same name
#' are row-bound.
#'
#' @param ... `loom` objects, or named `sf` data frames to add as node types.
#' @param directed Logical; see [loom()].
#' @return A `loom`.
#' @export
#' @examples
#' a <- graph_knn(loomtown$pois, k = 3, type = "poi")
#' b <- graph_contiguity(loomtown$zones, type = "zone")
#' g <- weave(a, b)
#' g
weave <- function(..., directed = FALSE) {
  parts <- list(...)
  nms <- names(parts)
  if (is.null(nms)) nms <- rep("", length(parts))
  nodes <- list()
  edges <- list()
  for (i in seq_along(parts)) {
    p <- parts[[i]]
    if (is_loom(p)) {
      for (t in names(p$nodes)) nodes <- .merge_layer(nodes, t, p$nodes[[t]])
      for (r in names(p$edges)) {
        edges[[r]] <- if (is.null(edges[[r]])) p$edges[[r]] else
          .rbind_edges(edges[[r]], p$edges[[r]])
      }
    } else if (inherits(p, "sf")) {
      if (nms[i] == "") stop("sf layers passed to weave() must be named.",
                             call. = FALSE)
      nodes <- .merge_layer(nodes, nms[i], .prepare_nodes(p, nms[i]))
    } else {
      stop("weave() takes loom objects and named sf data frames.",
           call. = FALSE)
    }
  }
  nodes <- lapply(nodes, function(n) {
    attr(n, "loom_type") <- NULL
    n
  })
  loom(nodes, edges, directed = directed)
}

.merge_layer <- function(nodes, type, layer) {
  if (is.null(nodes[[type]])) {
    nodes[[type]] <- layer
    return(nodes)
  }
  old <- nodes[[type]]
  shared <- intersect(old$node_id, layer$node_id)
  if (length(shared) > 0L) {
    same <- identical(sf::st_geometry(old)[match(shared, old$node_id)],
                      sf::st_geometry(layer)[match(shared, layer$node_id)])
    if (!same) {
      stop(sprintf(paste0("Node type '%s' appears twice with clashing ",
                          "node_id values; rename one type."), type),
           call. = FALSE)
    }
    layer <- layer[!layer$node_id %in% shared, ]
  }
  if (nrow(layer) > 0L) {
    common <- union(names(old), names(layer))
    for (cl in setdiff(common, names(old))) old[[cl]] <- NA
    for (cl in setdiff(common, names(layer))) layer[[cl]] <- NA
    gc_old <- attr(old, "sf_column")
    layer <- sf::st_set_geometry(layer, gc_old)
    nodes[[type]] <- rbind(old, layer[, names(old)])
  }
  nodes
}

.rbind_edges <- function(a, b) {
  cols <- union(names(a), names(b))
  for (cl in setdiff(cols, names(a))) a[[cl]] <- NA
  for (cl in setdiff(cols, names(b))) b[[cl]] <- NA
  if (inherits(a, "sf") && inherits(b, "sf")) {
    b <- sf::st_set_geometry(b, attr(a, "sf_column"))
    return(rbind(a, b[, names(a)]))
  }
  a <- as.data.frame(if (inherits(a, "sf")) sf::st_drop_geometry(a) else a)
  b <- as.data.frame(if (inherits(b, "sf")) sf::st_drop_geometry(b) else b)
  rbind(a, b[, names(a)])
}

#' Subset a loom by node ids
#'
#' Keeps the given nodes of each type and the edges whose both ends are kept.
#' Types not named in `keep` are kept whole.
#'
#' @param x A `loom`.
#' @param keep A named list of character `node_id` vectors, one per type.
#' @param drop_empty Drop node types that end up with no nodes.
#' @return A `loom`.
#' @export
#' @examples
#' g <- graph_delaunay(loomtown$pois)
#' loom_subset(g, list(node = c("1", "2", "3", "4")))
loom_subset <- function(x, keep, drop_empty = FALSE) {
  stopifnot(is_loom(x), is.list(keep))
  for (t in names(keep)) {
    x$nodes[[t]] <- x$nodes[[t]][x$nodes[[t]]$node_id %in% keep[[t]], ]
  }
  for (r in names(x$edges)) {
    p <- .split_relation(r)
    e <- x$edges[[r]]
    ok <- e$from %in% x$nodes[[p[1]]]$node_id & e$to %in% x$nodes[[p[3]]]$node_id
    x$edges[[r]] <- e[ok, ]
  }
  if (drop_empty) {
    empty <- names(x$nodes)[vapply(x$nodes, nrow, integer(1)) == 0L]
    x$nodes[empty] <- NULL
    rel <- names(x$edges)
    gone <- vapply(rel, function(r) any(.split_relation(r)[c(1, 3)] %in% empty),
                   logical(1))
    x$edges[rel[gone]] <- NULL
  }
  x
}

#' Rename node types or relations
#'
#' @param x A `loom`.
#' @param types A named character vector, `c(old = "new")`, for node types.
#' @param relations A named character vector, `c(old = "new")`, for relation
#'   names (the middle part of a relation key).
#' @return A `loom`.
#' @export
#' @examples
#' g <- graph_knn(loomtown$pois, k = 2)
#' loom_rename(g, types = c(node = "poi"), relations = c(knn = "near"))
loom_rename <- function(x, types = NULL, relations = NULL) {
  stopifnot(is_loom(x))
  if (length(types)) {
    nn <- names(x$nodes)
    nn[nn %in% names(types)] <- types[nn[nn %in% names(types)]]
    names(x$nodes) <- nn
  }
  if (length(x$edges)) {
    keys <- vapply(names(x$edges), function(r) {
      p <- .split_relation(r)
      if (length(types)) p[c(1, 3)] <- ifelse(p[c(1, 3)] %in% names(types),
                                              types[p[c(1, 3)]], p[c(1, 3)])
      if (length(relations) && p[2] %in% names(relations)) {
        p[2] <- relations[[p[2]]]
      }
      paste(p, collapse = "|")
    }, character(1))
    names(x$edges) <- keys
  }
  x
}
