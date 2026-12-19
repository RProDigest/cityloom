# Morphology: tessellation and place/movement graphs -------------------------

#' Street enclosures
#'
#' Polygonises a street network, together with the edge of an optional study
#' area, into the blocks it encloses.
#'
#' @param streets Street segments in a projected CRS.
#' @param limit Optional polygon (`sf` or `sfc`) closing the study area.
#'   Defaults to a 50 m buffer around the convex hull of the streets.
#' @return An `sf` data frame of enclosure polygons with an `enclosure_id`.
#' @export
#' @examples
#' enc <- street_enclosures(loomtown$streets)
#' nrow(enc)
street_enclosures <- function(streets, limit = NULL) {
  streets <- .lines_only(streets)
  crs <- sf::st_crs(streets)
  if (is.null(limit)) {
    limit <- sf::st_buffer(sf::st_convex_hull(sf::st_union(streets)), 50)
  }
  limit <- sf::st_union(sf::st_geometry(limit))
  lines <- c(sf::st_geometry(streets), sf::st_cast(sf::st_boundary(limit),
                                                    "MULTILINESTRING"))
  noded <- sf::st_union(lines)
  poly <- sf::st_collection_extract(sf::st_polygonize(noded), "POLYGON")
  poly <- poly[as.numeric(sf::st_area(poly)) > 0]
  poly <- suppressWarnings(sf::st_intersection(poly, limit))
  poly <- .polys(poly)
  sf::st_sf(enclosure_id = as.character(seq_along(poly)),
            geometry = sf::st_sfc(poly, crs = crs))
}

#' Morphological tessellation
#'
#' Splits space into one cell per building: the Voronoi diagram of points
#' sampled along slightly shrunk building outlines, dissolved by building
#' (Fleischmann et al. 2020). With `enclosures`, cells are also cut by the
#' street blocks, so no cell crosses a street (enclosed tessellation).
#'
#' @param buildings An `sf` data frame of building polygons in a projected
#'   CRS.
#' @param limit Optional polygon bounding the tessellation. Defaults to a
#'   100 m buffer around the buildings.
#' @param enclosures Optional enclosure polygons, for example from
#'   [street_enclosures()].
#' @param segment Spacing (map units) of the points sampled along outlines.
#' @param shrink Inward buffer applied to outlines before sampling, so that
#'   touching buildings still get separate cells.
#' @param id_col Optional building id column. Defaults to a `building_id`
#'   column when there is one, otherwise row numbers.
#' @return An `sf` data frame of cells with `building_id` (and
#'   `enclosure_id` when enclosures are given) and the building attributes.
#' @references Fleischmann, M., Feliciotti, A., Romice, O. and Porta, S.
#'   (2020) Morphological tessellation as a way of partitioning space.
#'   *Computers, Environment and Urban Systems*, 80, 101441.
#' @export
#' @examples
#' cells <- tessellate(loomtown$buildings[1:40, ])
#' plot(sf::st_geometry(cells))
tessellate <- function(buildings, limit = NULL, enclosures = NULL,
                       segment = 2, shrink = 0.4, id_col = NULL) {
  buildings <- .check_sf(buildings, "buildings")
  .check_planar(buildings, "buildings")
  if (is.null(id_col) && "building_id" %in% names(buildings)) {
    id_col <- "building_id"
  }
  buildings <- .with_ids(buildings, id_col)
  crs <- sf::st_crs(buildings)
  geom <- sf::st_geometry(buildings)
  if (is.null(limit)) limit <- sf::st_buffer(sf::st_union(geom), 100)
  limit <- sf::st_union(sf::st_geometry(limit))
  shrunk <- suppressWarnings(sf::st_buffer(geom, -shrink))
  empty <- sf::st_is_empty(shrunk)
  shrunk[empty] <- geom[empty]
  outline <- sf::st_segmentize(sf::st_boundary(shrunk), segment)
  pts_list <- lapply(seq_along(outline), function(k) {
    m <- sf::st_coordinates(outline[k])[, 1:2, drop = FALSE]
    m <- m[!duplicated(paste(m[, 1], m[, 2])), , drop = FALSE]
    cbind(m, k)
  })
  pm <- do.call(rbind, pts_list)
  pm <- pm[!duplicated(paste(pm[, 1], pm[, 2])), , drop = FALSE]
  env <- sf::st_as_sfc(sf::st_bbox(sf::st_buffer(limit, 10)))
  vor <- sf::st_voronoi(sf::st_multipoint(pm[, 1:2]), envelope = env[[1]])
  vor <- sf::st_collection_extract(sf::st_sfc(vor, crs = crs), "POLYGON")
  pts <- sf::st_as_sf(data.frame(b = pm[, 3], x = pm[, 1], y = pm[, 2]),
                      coords = c("x", "y"), crs = crs)
  own <- sf::st_intersects(vor, pts)
  owner <- vapply(own, function(v) if (length(v)) pts$b[v[1]] else NA_real_,
                  numeric(1))
  ok <- !is.na(owner)
  cells <- lapply(split(seq_along(vor)[ok], owner[ok]), function(idx) {
    sf::st_union(vor[idx])[[1]]
  })
  bid <- as.integer(names(cells))
  cells <- sf::st_sfc(cells, crs = crs)
  cells <- suppressWarnings(sf::st_intersection(cells, limit))
  if (!is.null(enclosures)) {
    enclosures <- .check_sf(enclosures, "enclosures")
    if (!"enclosure_id" %in% names(enclosures)) {
      enclosures$enclosure_id <- as.character(seq_len(nrow(enclosures)))
    }
    bpt <- .rep_points(buildings)[bid]
    in_enc <- sf::st_intersects(bpt, enclosures)
    eid <- vapply(in_enc, function(v) if (length(v)) v[1] else NA_integer_,
                  integer(1))
    cut <- lapply(seq_along(cells), function(k) {
      if (is.na(eid[k])) return(cells[[k]])
      g <- suppressWarnings(sf::st_intersection(cells[[k]],
                                                sf::st_geometry(enclosures)[[eid[k]]]))
      if (sf::st_is_empty(g)) cells[[k]] else g
    })
    cells <- sf::st_sfc(cut, crs = crs)
  }
  cells <- .polys(sf::st_make_valid(cells))
  if (length(cells) != length(bid)) {
    stop("Tessellation produced mixed geometries; try a larger `segment`.",
         call. = FALSE)
  }
  attrs <- sf::st_drop_geometry(buildings)[bid, , drop = FALSE]
  out <- sf::st_sf(building_id = buildings$node_id[bid],
                   attrs[, setdiff(names(attrs), c("node_id", "building_id")),
                         drop = FALSE],
                   geometry = cells)
  if (!is.null(enclosures)) {
    out$enclosure_id <- enclosures$enclosure_id[eid]
  }
  rownames(out) <- NULL
  out
}

#' Morphological graph of places and movement
#'
#' Builds the heterogeneous urban-form graph of buildings (as tessellation
#' cells, the "place" layer) and street segments (the "movement" layer), with
#' three relations:
#'
#' * `place|touches|place`: adjacent cells (queen or rook contiguity);
#' * `movement|connects|movement`: segments sharing a junction, with the
#'   deflection angle;
#' * `place|faces|movement`: each cell to the street segments it fronts
#'   (within `tolerance`), or to its nearest segment within `max_access`.
#'
#' Optionally the study area is cut to the streets within a network distance
#' of a centre point.
#'
#' @param buildings Building polygons, projected CRS.
#' @param streets Street segments, same CRS.
#' @param center Optional point; with `distance`, keeps the streets within
#'   that network distance and the buildings near them.
#' @param distance Network distance from `center`.
#' @param rule Contiguity rule for cells, `"queen"` or `"rook"`.
#' @param enclosed Cut cells by street enclosures (recommended).
#' @param tolerance Distance within which a cell counts as fronting a
#'   segment.
#' @param max_access Largest distance for the nearest-segment fallback.
#' @param segment,shrink Passed to [tessellate()].
#' @param building_id Optional building id column (see [tessellate()]).
#' @return A `loom` with node types `"place"` and `"movement"`.
#' @export
#' @examples
#' g <- graph_morphology(loomtown$buildings, loomtown$streets)
#' g
graph_morphology <- function(buildings, streets, center = NULL, distance = NULL,
                             rule = c("queen", "rook"), enclosed = TRUE,
                             tolerance = 1, max_access = 100, segment = 2,
                             shrink = 0.4, building_id = NULL) {
  rule <- match.arg(rule)
  buildings <- .check_sf(buildings, "buildings")
  streets <- .lines_only(streets)
  .check_planar(buildings, "buildings")
  streets <- .with_ids(streets)
  if (!is.null(center) && !is.null(distance)) {
    sub <- graph_filter_distance(streets_to_graph(streets), center, distance)
    keep_j <- sub$nodes$junction$node_id
    ep <- .endpoints(streets)
    in_reach <- as.character(ep$from) %in% keep_j | as.character(ep$to) %in% keep_j
    streets <- streets[in_reach, ]
    if (nrow(streets) == 0L) stop("No streets within `distance`.", call. = FALSE)
    near <- lengths(sf::st_is_within_distance(.rep_points(buildings), streets,
                                              dist = max_access)) > 0
    buildings <- buildings[near, ]
  }
  limit <- sf::st_buffer(sf::st_convex_hull(sf::st_union(
    c(sf::st_geometry(streets), sf::st_geometry(buildings)))), 20)
  enc <- if (enclosed) street_enclosures(streets, limit) else NULL
  cells <- tessellate(buildings, limit = limit, enclosures = enc,
                      segment = segment, shrink = shrink, id_col = building_id)
  cells$node_id <- cells$building_id
  place_g <- graph_contiguity(cells, rule = rule, type = "place",
                              id_col = "node_id")
  move_g <- graph_dual(streets)
  move_g <- loom_rename(move_g, types = c(segment = "movement"))
  # place faces movement
  near <- sf::st_is_within_distance(cells, streets, dist = tolerance)
  i <- rep(seq_along(near), lengths(near))
  j <- unlist(near)
  none <- which(lengths(near) == 0L)
  if (length(none)) {
    nf <- sf::st_nearest_feature(cells[none, ], streets)
    dd <- as.numeric(sf::st_distance(cells[none, ], streets[nf, ],
                                     by_element = TRUE))
    ok <- dd <= max_access
    i <- c(i, none[ok])
    j <- c(j, nf[ok])
  }
  cp <- .rep_points(cells)
  link <- sf::st_nearest_points(cp[i], sf::st_geometry(streets)[j],
                                pairwise = TRUE)
  faces <- sf::st_sf(from = cells$node_id[i], to = streets$node_id[j],
                     weight = as.numeric(sf::st_length(link)),
                     geometry = link)
  nodes <- list(place = place_g$nodes$place, movement = move_g$nodes$movement)
  edges <- list("place|touches|place" = place_g$edges[[1]],
                "movement|connects|movement" = move_g$edges[[1]],
                "place|faces|movement" = faces)
  loom(nodes, edges)
}
