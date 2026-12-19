# Graph machine learning: features, splits, tensors, PyG export ---------------

#' Add geometric node features
#'
#' Computes shape and size descriptors for every node layer, so graphs carry
#' informative node features before export to a graph neural network.
#'
#' * Polygons: `area`, `perimeter`, `compactness` (4 pi area / perimeter^2),
#'   `elongation` (short side / long side of the minimum rotated rectangle)
#'   and `orientation` (degrees, 0 to 180, of its long side).
#' * Lines: `length`, `straightness` (end-to-end distance / length) and
#'   `bearing` (degrees, 0 to 180).
#' * All layers: `degree` per relation, as `deg_<relation>`.
#'
#' @param x A `loom`.
#' @param degree Add per-relation degree columns.
#' @return The `loom` with feature columns added to each node layer.
#' @export
#' @examples
#' g <- loom_featurise(graph_contiguity(loomtown$zones))
#' head(sf::st_drop_geometry(loom_nodes(g)))
loom_featurise <- function(x, degree = TRUE) {
  stopifnot(is_loom(x))
  for (t in names(x$nodes)) {
    n <- x$nodes[[t]]
    g <- sf::st_geometry(n)
    gt <- as.character(sf::st_geometry_type(g))
    if (all(gt %in% c("POLYGON", "MULTIPOLYGON"))) {
      a <- as.numeric(sf::st_area(g))
      p <- as.numeric(sf::st_length(sf::st_boundary(g)))
      n$area <- a
      n$perimeter <- p
      n$compactness <- ifelse(p > 0, 4 * pi * a / p^2, NA_real_)
      mrr <- sf::st_minimum_rotated_rectangle(g)
      sides <- t(vapply(mrr, function(r) {
        m <- unclass(r)[[1]][1:3, 1:2]
        s1 <- sqrt(sum((m[2, ] - m[1, ])^2))
        s2 <- sqrt(sum((m[3, ] - m[2, ])^2))
        long <- if (s1 >= s2) m[2, ] - m[1, ] else m[3, ] - m[2, ]
        ang <- (atan2(long[2], long[1]) * 180 / pi) %% 180
        c(min(s1, s2), max(s1, s2), ang)
      }, numeric(3)))
      n$elongation <- ifelse(sides[, 2] > 0, sides[, 1] / sides[, 2], NA_real_)
      n$orientation <- sides[, 3]
    } else if (all(gt %in% c("LINESTRING", "MULTILINESTRING"))) {
      len <- as.numeric(sf::st_length(g))
      se <- t(vapply(g, function(l) {
        m <- sf::st_coordinates(l)[, 1:2, drop = FALSE]
        c(m[1, ], m[nrow(m), ])
      }, numeric(4)))
      chord <- sqrt((se[, 3] - se[, 1])^2 + (se[, 4] - se[, 2])^2)
      n$length <- len
      n$straightness <- ifelse(len > 0, chord / len, NA_real_)
      n$bearing <- (atan2(se[, 4] - se[, 2], se[, 3] - se[, 1]) * 180 / pi) %% 180
    }
    if (degree) {
      for (r in names(x$edges)) {
        p <- .split_relation(r)
        if (!t %in% p[c(1, 3)]) next
        e <- x$edges[[r]]
        ends <- c(if (p[1] == t) e$from, if (p[3] == t) e$to)
        n[[paste0("deg_", p[2])]] <- as.numeric(table(factor(ends, n$node_id)))
      }
    }
    x$nodes[[t]] <- n
  }
  x
}

#' Spatially blocked train, validation and test split
#'
#' Assigns the nodes of one type to `"train"`, `"val"` and `"test"` by square
#' spatial blocks rather than at random. Neighbouring nodes then share a
#' split, which limits the spatial leakage that makes random splits
#' over-optimistic for urban graph models.
#'
#' @param x A `loom`.
#' @param type Node type to split. Defaults to the first type.
#' @param prop Proportions for train, validation and test.
#' @param block_size Side of the square blocks in map units. Defaults to
#'   one fifth of the layer's larger extent.
#' @param seed Optional seed; the global random state is restored.
#' @return The `loom` with `split` (character) and `block` (integer)
#'   columns on that node type.
#' @export
#' @examples
#' g <- loom_split(graph_knn(loomtown$buildings, k = 4), seed = 42)
#' table(loom_nodes(g)$split)
loom_split <- function(x, type = NULL, prop = c(0.7, 0.15, 0.15),
                       block_size = NULL, seed = NULL) {
  stopifnot(is_loom(x), length(prop) == 3L, all(prop >= 0))
  prop <- prop / sum(prop)
  type <- if (is.null(type)) names(x$nodes)[1] else type
  n <- x$nodes[[type]]
  xy <- .coords(.rep_points(n))
  if (is.null(block_size)) {
    block_size <- max(diff(range(xy[, 1])), diff(range(xy[, 2])), 1) / 5
  }
  bx <- floor((xy[, 1] - min(xy[, 1])) / block_size)
  by <- floor((xy[, 2] - min(xy[, 2])) / block_size)
  block <- as.integer(factor(paste(bx, by)))
  nb <- max(block)
  ord <- .with_seed(seed, sample.int(nb))
  sizes <- tabulate(block, nb)[ord]
  cum <- cumsum(sizes) / sum(sizes)
  lab <- ifelse(cum <= prop[1] + 1e-12, "train",
                ifelse(cum <= prop[1] + prop[2] + 1e-12, "val", "test"))
  if (!"train" %in% lab) lab[1] <- "train"
  split <- character(nb)
  split[ord] <- lab
  n$block <- block
  n$split <- split[block]
  x$nodes[[type]] <- n
  x
}

#' Tensor-ready arrays in PyTorch Geometric layout
#'
#' Converts a `loom` into plain R matrices laid out like a PyTorch Geometric
#' `HeteroData` object: a feature matrix `x` per node type and a 2-row,
#' zero-based `edge_index` (plus `edge_attr`) per relation. Use the result
#' with the 'torch' package, or write it out with [write_heterodata()].
#'
#' @param x A `loom`.
#' @param features Optional named list of column names per node type. By
#'   default all numeric columns (except ids) are used.
#' @param edge_features Optional named list of edge columns per relation. By
#'   default all numeric edge columns.
#' @param coords Add the representative point coordinates as features.
#' @param scale Standardise each feature column to mean 0 and sd 1.
#' @param na_value Value that replaces missing features.
#' @return A list with `node_types`, `edge_types`, `x` (named list of
#'   matrices), `node_id` (named list), `edge_index` and `edge_attr` (named
#'   lists keyed by relation), and `y`/`split` where present.
#' @export
#' @examples
#' g <- loom_featurise(graph_morphology(loomtown$buildings, loomtown$streets))
#' tt <- loom_tensors(g)
#' lapply(tt$x, dim)
#' lapply(tt$edge_index, dim)
loom_tensors <- function(x, features = NULL, edge_features = NULL,
                         coords = TRUE, scale = TRUE, na_value = 0) {
  stopifnot(is_loom(x))
  skip <- c("node_id", "split", "block", "y")
  xs <- list(); ids <- list(); split <- list(); y <- list(); fnames <- list()
  for (t in names(x$nodes)) {
    n <- x$nodes[[t]]
    d <- sf::st_drop_geometry(n)
    cols <- if (!is.null(features[[t]])) features[[t]] else
      names(d)[vapply(d, function(v) is.numeric(v) || is.logical(v),
                      logical(1)) & !names(d) %in% skip]
    m <- if (length(cols)) as.matrix(data.frame(lapply(d[cols], as.numeric)))
         else matrix(numeric(0), nrow(d), 0)
    if (coords) {
      xy <- .coords(.rep_points(n))
      m <- cbind(m, xy)
      cols <- c(cols, "coord_x", "coord_y")
    }
    m <- .scale_cols(m, scale, na_value)
    colnames(m) <- cols
    xs[[t]] <- m
    fnames[[t]] <- cols
    ids[[t]] <- n$node_id
    if ("split" %in% names(d)) split[[t]] <- d$split
    if ("y" %in% names(d)) y[[t]] <- d$y
  }
  ei <- list(); ea <- list()
  for (r in names(x$edges)) {
    p <- .split_relation(r)
    e <- x$edges[[r]]
    i <- match(e$from, ids[[p[1]]]) - 1L
    j <- match(e$to, ids[[p[3]]]) - 1L
    if (p[1] == p[3] && !isTRUE(attr(x, "directed"))) {
      i2 <- c(i, j); j <- c(j, i); i <- i2
      e <- rbind(as.data.frame(sf::st_drop_geometry(e)),
                 as.data.frame(sf::st_drop_geometry(e)))
    } else {
      e <- as.data.frame(sf::st_drop_geometry(e))
    }
    ei[[r]] <- rbind(as.integer(i), as.integer(j))
    ecols <- if (!is.null(edge_features[[r]])) edge_features[[r]] else
      names(e)[vapply(e, is.numeric, logical(1)) & !names(e) %in% c("from", "to")]
    em <- if (length(ecols)) as.matrix(data.frame(lapply(e[ecols], as.numeric)))
          else matrix(numeric(0), nrow(e), 0)
    em <- .scale_cols(em, scale, na_value)
    colnames(em) <- ecols
    ea[[r]] <- em
  }
  out <- list(node_types = names(x$nodes), edge_types = names(x$edges),
              x = xs, feature_names = fnames, node_id = ids,
              edge_index = ei, edge_attr = ea)
  if (length(split)) out$split <- split
  if (length(y)) out$y <- y
  class(out) <- c("loom_tensors", "list")
  out
}

.scale_cols <- function(m, scale, na_value) {
  if (ncol(m) == 0L) return(m)
  if (scale) {
    for (k in seq_len(ncol(m))) {
      v <- m[, k]
      s <- stats::sd(v, na.rm = TRUE)
      mu <- mean(v, na.rm = TRUE)
      m[, k] <- if (is.finite(s) && s > 0) (v - mu) / s else v - mu
    }
  }
  m[!is.finite(m)] <- na_value
  m
}

#' @export
print.loom_tensors <- function(x, ...) {
  cat("<loom_tensors> PyTorch Geometric layout\n")
  for (t in x$node_types) {
    cat(sprintf("  x[%s]: %d x %d\n", t, nrow(x$x[[t]]), ncol(x$x[[t]])))
  }
  for (r in x$edge_types) {
    cat(sprintf("  edge_index[%s]: 2 x %d\n", r, ncol(x$edge_index[[r]])))
  }
  invisible(x)
}

# Minimal NumPy .npy writer (format version 1.0), column-major data.
.write_npy <- function(m, path, dtype = c("<f8", "<i4")) {
  dtype <- match.arg(dtype)
  m <- as.matrix(m)
  shape <- if (ncol(m) == 1L && is.null(dim(m))) sprintf("(%d,)", length(m)) else
    sprintf("(%d, %d)", nrow(m), ncol(m))
  hdr <- sprintf("{'descr': '%s', 'fortran_order': True, 'shape': %s, }",
                 dtype, shape)
  total <- 10L + nchar(hdr) + 1L
  pad <- (64L - total %% 64L) %% 64L
  hdr <- paste0(hdr, strrep(" ", pad), "\n")
  con <- file(path, "wb")
  on.exit(close(con))
  writeBin(as.raw(c(0x93, charToRaw("NUMPY"), 0x01, 0x00)), con)
  writeBin(as.integer(nchar(hdr)), con, size = 2L, endian = "little")
  writeBin(charToRaw(hdr), con)
  if (dtype == "<f8") {
    writeBin(as.double(m), con, size = 8L, endian = "little")
  } else {
    writeBin(as.integer(m), con, size = 4L, endian = "little")
  }
  invisible(path)
}

.json_str <- function(x) {
  x <- gsub("\\\\", "\\\\\\\\", x)
  x <- gsub("\"", "\\\\\"", x)
  paste0("\"", x, "\"")
}

#' Write a loom as files that load into PyTorch Geometric
#'
#' Writes one NumPy `.npy` file per feature matrix, edge index and edge
#' attribute matrix, a `metadata.json` describing them, and a short Python
#' script, `load_heterodata.py`, that rebuilds a `torch_geometric.data.
#' HeteroData` object. No Python is needed on the R side.
#'
#' @param x A `loom` or the output of [loom_tensors()].
#' @param dir Output folder (created if needed).
#' @param ... Passed to [loom_tensors()] when `x` is a `loom`.
#' @return The folder path, invisibly.
#' @export
#' @examples
#' g <- loom_featurise(graph_contiguity(loomtown$zones, type = "zone"))
#' out <- write_heterodata(g, file.path(tempdir(), "zones_pyg"))
#' list.files(out)
write_heterodata <- function(x, dir, ...) {
  tt <- if (inherits(x, "loom_tensors")) x else loom_tensors(x, ...)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  safe <- function(s) gsub("[^A-Za-z0-9_]+", "__", s)
  node_json <- character()
  for (t in tt$node_types) {
    f <- paste0("x_", safe(t), ".npy")
    .write_npy(tt$x[[t]], file.path(dir, f), "<f8")
    extra <- ""
    if (!is.null(tt$split[[t]])) {
      sm <- matrix(match(tt$split[[t]], c("train", "val", "test")) - 1L, ncol = 1)
      sm[is.na(sm)] <- -1L
      sf_ <- paste0("split_", safe(t), ".npy")
      .write_npy(sm, file.path(dir, sf_), "<i4")
      extra <- paste0(", \"split\": ", .json_str(sf_))
    }
    feats <- paste(vapply(tt$feature_names[[t]], .json_str, character(1)),
                   collapse = ", ")
    node_json <- c(node_json, sprintf(
      "    %s: {\"x\": %s, \"num_nodes\": %d, \"features\": [%s]%s}",
      .json_str(t), .json_str(f), nrow(tt$x[[t]]), feats, extra))
  }
  edge_json <- character()
  for (r in tt$edge_types) {
    p <- .split_relation(r)
    fi <- paste0("edge_index_", safe(r), ".npy")
    .write_npy(tt$edge_index[[r]], file.path(dir, fi), "<i4")
    fa <- "null"
    if (ncol(tt$edge_attr[[r]]) > 0L) {
      fa_ <- paste0("edge_attr_", safe(r), ".npy")
      .write_npy(tt$edge_attr[[r]], file.path(dir, fa_), "<f8")
      fa <- .json_str(fa_)
    }
    edge_json <- c(edge_json, sprintf(
      "    {\"src\": %s, \"rel\": %s, \"dst\": %s, \"edge_index\": %s, \"edge_attr\": %s}",
      .json_str(p[1]), .json_str(p[2]), .json_str(p[3]), .json_str(fi), fa))
  }
  json <- paste0("{\n  \"format\": \"cityloom-heterodata-1\",\n",
                 "  \"nodes\": {\n", paste(node_json, collapse = ",\n"), "\n  },\n",
                 "  \"edges\": [\n", paste(edge_json, collapse = ",\n"), "\n  ]\n}\n")
  writeLines(json, file.path(dir, "metadata.json"), useBytes = TRUE)
  writeLines(.loader_py, file.path(dir, "load_heterodata.py"))
  invisible(dir)
}

.loader_py <- c(
  "\"\"\"Load a cityloom export as a torch_geometric HeteroData object.\"\"\"",
  "import json, os",
  "import numpy as np",
  "import torch",
  "from torch_geometric.data import HeteroData",
  "",
  "",
  "def load_heterodata(folder):",
  "    with open(os.path.join(folder, 'metadata.json')) as f:",
  "        meta = json.load(f)",
  "    data = HeteroData()",
  "    for ntype, info in meta['nodes'].items():",
  "        x = np.load(os.path.join(folder, info['x']))",
  "        data[ntype].x = torch.tensor(np.ascontiguousarray(x), dtype=torch.float)",
  "        data[ntype].num_nodes = info['num_nodes']",
  "        if 'split' in info:",
  "            s = np.load(os.path.join(folder, info['split'])).ravel()",
  "            for k, name in enumerate(['train', 'val', 'test']):",
  "                data[ntype][name + '_mask'] = torch.tensor(s == k)",
  "    for e in meta['edges']:",
  "        key = (e['src'], e['rel'], e['dst'])",
  "        ei = np.load(os.path.join(folder, e['edge_index']))",
  "        data[key].edge_index = torch.tensor(np.ascontiguousarray(ei), dtype=torch.long)",
  "        if e['edge_attr']:",
  "            ea = np.load(os.path.join(folder, e['edge_attr']))",
  "            data[key].edge_attr = torch.tensor(np.ascontiguousarray(ea), dtype=torch.float)",
  "    return data",
  "",
  "",
  "if __name__ == '__main__':",
  "    print(load_heterodata(os.path.dirname(os.path.abspath(__file__))))"
)
