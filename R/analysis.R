# Network analysis: centrality and accessibility ------------------------------

#' Node centrality, global or within a radius
#'
#' Computes centrality measures over the whole `loom` (all node types and
#' relations together) and adds them as columns to the node layers. With
#' `radius`, betweenness, closeness and harmonic centrality are computed
#' locally: only paths whose cost is at most `radius` are counted, as in
#' multiple centrality assessment of street networks (Porta et al., 2006).
#'
#' Measures:
#' * `"degree"`: number of incident edges; `"strength"`: sum of `weight`.
#' * `"betweenness"`: shortest paths passing through the node.
#' * `"closeness"`: inverse mean cost to reachable nodes.
#' * `"harmonic"`: sum of inverse costs to other nodes (robust on
#'   disconnected graphs).
#' * `"eigenvector"` and `"pagerank"`: spectral importance (`radius` is
#'   ignored).
#'
#' @param x A `loom`, or street segments (converted with
#'   [streets_to_graph()]).
#' @param measures Character vector of measures (see Details).
#' @param weight Edge column used as path cost (and summed for
#'   `"strength"`). Missing values count as
#'   0. Use `NULL` for unweighted (hop count) centrality. Eigenvector and
#'   PageRank centrality always use the unweighted structure, because
#'   `weight` is usually a cost rather than a connection strength.
#' @param radius Optional cost cut-off for local centrality, in the units of
#'   `weight` (hops if `weight = NULL`).
#' @param normalized Normalise betweenness, closeness and harmonic
#'   centrality.
#' @param types Node types to receive the columns. Defaults to all types.
#' @return The `loom` with one new column per measure on each node layer in
#'   `types`. When `radius` is set, local measures are suffixed `_r<radius>`.
#' @references Porta, S., Crucitti, P. and Latora, V. (2006). The network
#'   analysis of urban streets: a primal approach. *Environment and Planning
#'   B*, 33(5), 705--725. \doi{10.1068/b32045}
#' @export
#' @examples
#' g <- streets_to_graph(loomtown$streets)
#' g <- loom_centrality(g, c("degree", "betweenness", "closeness"))
#' head(loom_nodes(g)[, c("node_id", "degree", "betweenness", "closeness")])
#' # local betweenness within 300 m of street distance
#' g <- loom_centrality(g, "betweenness", radius = 300)
#' summary(loom_nodes(g)$betweenness_r300)
loom_centrality <- function(x, measures = c("degree", "betweenness", "closeness"),
                            weight = "weight", radius = NULL,
                            normalized = FALSE, types = NULL) {
  if (!is_loom(x)) x <- streets_to_graph(x)
  all_m <- c("degree", "strength", "betweenness", "closeness", "harmonic",
             "eigenvector", "pagerank")
  measures <- unique(match.arg(measures, all_m, several.ok = TRUE))
  if (!is.null(radius) && (!is.numeric(radius) || length(radius) != 1L ||
                           radius <= 0)) {
    stop("`radius` must be a single positive number.", call. = FALSE)
  }
  types <- if (is.null(types)) names(x$nodes) else types
  bad <- setdiff(types, names(x$nodes))
  if (length(bad)) {
    stop(sprintf("No node type(s): %s", paste(bad, collapse = ", ")),
         call. = FALSE)
  }
  g <- as.igraph.loom(x, weight = if (is.null(weight)) "" else weight,
                      keep_geometry = FALSE)
  w <- if (is.null(weight) || igraph::ecount(g) == 0L ||
           is.null(igraph::edge_attr(g, "weight"))) {
    NULL
  } else {
    v <- igraph::E(g)$weight
    v[is.na(v)] <- 0
    if (any(v < 0)) stop("Edge weights must not be negative.", call. = FALSE)
    v
  }
  cutoff <- if (is.null(radius)) -1 else radius
  sfx <- if (is.null(radius)) "" else paste0("_r", format(radius, trim = TRUE,
                                                           scientific = FALSE))
  mode <- if (igraph::is_directed(g)) "out" else "all"
  res <- list()
  for (m in measures) {
    val <- switch(m,
      degree = igraph::degree(g, mode = mode),
      strength = igraph::strength(g, mode = mode, weights = w),
      betweenness = igraph::betweenness(g, weights = w, cutoff = cutoff,
                                        normalized = normalized),
      closeness = suppressWarnings(
        igraph::closeness(g, mode = mode, weights = w, cutoff = cutoff,
                          normalized = normalized)),
      harmonic = {
        h <- igraph::harmonic_centrality(g, mode = mode, weights = w,
                                         cutoff = cutoff)
        if (normalized && igraph::vcount(g) > 1L) h / (igraph::vcount(g) - 1L)
        else h
      },
      eigenvector = igraph::eigen_centrality(
        igraph::as.undirected(g, mode = "collapse", edge.attr.comb = "ignore"),
        weights = NA)$vector,
      pagerank = igraph::page_rank(g, weights = NA)$vector)
    local <- m %in% c("betweenness", "closeness", "harmonic")
    res[[paste0(m, if (local) sfx else "")]] <- as.numeric(val)
  }
  vn <- igraph::V(g)$name
  for (t in types) {
    idx <- match(paste(t, x$nodes[[t]]$node_id, sep = ":"), vn)
    for (cl in names(res)) x$nodes[[t]][[cl]] <- res[[cl]][idx]
  }
  x
}

#' Accessibility to opportunities
#'
#' For each origin, sums the opportunities (destinations, optionally
#' weighted by a value column) that can be reached, discounted by travel
#' cost. Costs are straight-line, city-block or along a street network.
#'
#' Decay functions of cost `d`:
#' * `"cumulative"`: 1 if `d <= threshold`, else 0 (count within reach).
#' * `"exponential"`: `exp(-d / beta)`.
#' * `"gaussian"`: `exp(-0.5 * (d / beta)^2)`.
#' * `"power"`: `d^(-beta)` (with `d` floored at 1).
#'
#' For the decaying forms, `threshold` (if given) still caps the cost
#' considered.
#'
#' @param origins,destinations `sf` objects (a point on each feature is
#'   used).
#' @param threshold Maximum cost. Required for `decay = "cumulative"`.
#' @param decay Decay function (see Details).
#' @param beta Decay parameter for the non-cumulative forms.
#' @param value Optional column of `destinations` holding opportunity sizes
#'   (for example jobs or floor area). Each destination counts 1 otherwise.
#' @param metric `"euclidean"`, `"manhattan"` or `"network"`.
#' @param network Street segments, needed when `metric = "network"`.
#' @param name Name of the output column.
#' @return `origins` with the accessibility column and `<name>_nearest`, the
#'   cost to the nearest destination.
#' @references Hansen, W. G. (1959). How accessibility shapes land use.
#'   *Journal of the American Institute of Planners*, 25(2), 73--76.
#'   \doi{10.1080/01944365908978307}
#' @export
#' @examples
#' # points of interest within 400 m along the streets of each building
#' b <- loom_accessibility(loomtown$buildings, loomtown$pois, threshold = 400,
#'                         metric = "network", network = loomtown$streets)
#' summary(b$access)
#' # gravity-type access to transit stops
#' z <- loom_accessibility(loomtown$zones, loomtown$stops,
#'                         decay = "exponential", beta = 250)
#' z[, c("access", "access_nearest")]
loom_accessibility <- function(origins, destinations, threshold = NULL,
                               decay = c("cumulative", "exponential",
                                         "gaussian", "power"),
                               beta = NULL, value = NULL,
                               metric = c("euclidean", "manhattan", "network"),
                               network = NULL, name = "access") {
  origins <- .check_sf(origins, "origins")
  destinations <- .check_sf(destinations, "destinations")
  .check_planar(origins, "origins")
  .check_planar(destinations, "destinations")
  decay <- match.arg(decay)
  metric <- .resolve_metric(metric, network)
  if (decay == "cumulative" && is.null(threshold)) {
    stop("decay = \"cumulative\" needs a `threshold`.", call. = FALSE)
  }
  if (decay != "cumulative" &&
      (is.null(beta) || !is.numeric(beta) || length(beta) != 1L || beta <= 0)) {
    stop("This decay needs a single positive `beta`.", call. = FALSE)
  }
  v <- if (is.null(value)) rep(1, nrow(destinations)) else {
    if (!value %in% names(destinations)) {
      stop(sprintf("Column '%s' is not in `destinations`.", value),
           call. = FALSE)
    }
    as.numeric(destinations[[value]])
  }
  v[is.na(v)] <- 0
  d <- if (metric == "network") {
    network_distance_matrix(origins, destinations, streets = network)
  } else {
    .dist_matrix(.coords(.rep_points(origins)),
                 .coords(.rep_points(destinations)), metric)
  }
  f <- switch(decay,
    cumulative = (d <= threshold) * 1,
    exponential = exp(-d / beta),
    gaussian = exp(-0.5 * (d / beta)^2),
    power = pmax(d, 1)^(-beta))
  if (decay != "cumulative" && !is.null(threshold)) f[d > threshold] <- 0
  f[!is.finite(d)] <- 0
  origins[[name]] <- as.numeric(f %*% v)
  nearest <- apply(d, 1, min)
  origins[[paste0(name, "_nearest")]] <- nearest
  origins
}

# Prediction round trip -------------------------------------------------------

#' Read a NumPy .npy file
#'
#' A small reader for `.npy` files (format versions 1 to 3) holding
#' booleans, integers or floats, such as model predictions or embeddings
#' saved from Python with `numpy.save()`. Together with
#' [write_heterodata()] it closes the loop between R and PyTorch Geometric.
#'
#' @param path Path to a `.npy` file.
#' @return A numeric (or logical) vector for 1-d arrays, a matrix for 2-d
#'   arrays, or an array.
#' @export
#' @examples
#' f <- tempfile(fileext = ".npy")
#' cityloom:::.write_npy(matrix(1:6 / 2, 3), f)
#' read_npy(f)
read_npy <- function(path) {
  con <- file(path, "rb")
  on.exit(close(con))
  magic <- readBin(con, "raw", 6L)
  if (!identical(magic, as.raw(c(0x93, charToRaw("NUMPY"))))) {
    stop("Not a NumPy .npy file.", call. = FALSE)
  }
  ver <- as.integer(readBin(con, "raw", 2L))
  hlen <- if (ver[1] == 1L) {
    readBin(con, "integer", 1L, size = 2L, signed = FALSE, endian = "little")
  } else {
    readBin(con, "integer", 1L, size = 4L, endian = "little")
  }
  hdr <- rawToChar(readBin(con, "raw", hlen))
  descr <- sub(".*'descr':\\s*'([^']+)'.*", "\\1", hdr)
  fortran <- grepl("'fortran_order':\\s*True", hdr)
  shp <- sub(".*'shape':\\s*\\(([^)]*)\\).*", "\\1", hdr)
  shp <- trimws(strsplit(shp, ",")[[1]])
  shp <- as.integer(shp[shp != ""])
  n <- if (length(shp)) prod(shp) else 1L
  endian <- if (substr(descr, 1, 1) == ">") "big" else "little"
  code <- substr(descr, 2, nchar(descr))
  vals <- switch(code,
    f8 = readBin(con, "double", n, size = 8L, endian = endian),
    f4 = readBin(con, "double", n, size = 4L, endian = endian),
    i8 = .int64_to_double(readBin(con, "raw", 8L * n), endian),
    i4 = readBin(con, "integer", n, size = 4L, endian = endian),
    i2 = readBin(con, "integer", n, size = 2L, endian = endian),
    i1 = readBin(con, "integer", n, size = 1L, endian = endian),
    u1 = readBin(con, "integer", n, size = 1L, signed = FALSE),
    u2 = readBin(con, "integer", n, size = 2L, signed = FALSE, endian = endian),
    b1 = as.logical(readBin(con, "integer", n, size = 1L, signed = FALSE)),
    stop(sprintf("Unsupported dtype '%s'.", descr), call. = FALSE))
  if (length(shp) <= 1L) return(vals)
  if (fortran) return(array(vals, dim = shp))
  aperm(array(vals, dim = rev(shp)))
}

.int64_to_double <- function(raw8, endian) {
  m <- matrix(as.integer(raw8), nrow = 8L)
  if (endian == "big") m <- m[8:1, , drop = FALSE]
  lo <- colSums(m[1:4, , drop = FALSE] * 256^(0:3))
  hi <- colSums(m[5:8, , drop = FALSE] * 256^(0:3))
  hi <- ifelse(hi >= 2^31, hi - 2^32, hi)
  hi * 2^32 + lo
}

#' Attach values to the nodes of one type
#'
#' Adds columns to a node layer in node order, the order used by
#' [loom_tensors()] and [write_heterodata()]. Use it to bring model
#' predictions or embeddings computed in Python back onto the map.
#'
#' @param x A `loom`.
#' @param type Node type.
#' @param values A vector, matrix or data frame with one row per node, or
#'   the path to a `.npy` file (read with [read_npy()]).
#' @param name Column name, or a prefix when `values` has several columns.
#' @return The `loom` with the new column(s).
#' @export
#' @examples
#' g <- graph_contiguity(loomtown$zones, type = "zone")
#' emb <- matrix(stats::rnorm(nrow(loomtown$zones) * 2), ncol = 2)
#' g <- loom_attach(g, "zone", emb, name = "emb")
#' names(loom_nodes(g))
loom_attach <- function(x, type, values, name = "value") {
  stopifnot(is_loom(x))
  if (!type %in% names(x$nodes)) {
    stop(sprintf("No node type '%s'.", type), call. = FALSE)
  }
  if (is.character(values) && length(values) == 1L) values <- read_npy(values)
  n <- nrow(x$nodes[[type]])
  if (is.null(dim(values))) {
    if (length(values) != n) {
      stop(sprintf("`values` has %d entries; node type '%s' has %d nodes.",
                   length(values), type, n), call. = FALSE)
    }
    x$nodes[[type]][[name]] <- values
    return(x)
  }
  values <- as.data.frame(values)
  if (nrow(values) != n) {
    stop(sprintf("`values` has %d rows; node type '%s' has %d nodes.",
                 nrow(values), type, n), call. = FALSE)
  }
  nm <- if (ncol(values) == 1L) name else paste0(name, "_", seq_len(ncol(values)))
  for (k in seq_len(ncol(values))) x$nodes[[type]][[nm[k]]] <- values[[k]]
  x
}
