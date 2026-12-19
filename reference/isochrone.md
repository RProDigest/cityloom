# Isochrones: the areas reachable within one or more costs

Computes the street network reachable from \`center\` within each
\`threshold\` and wraps it in a polygon. Shortest paths are computed
once, so many thresholds cost little more than one.

## Usage

``` r
isochrone(
  streets,
  center,
  threshold,
  method = c("concave", "convex", "buffer"),
  ratio = 0.3,
  buffer = 25,
  weight = "weight",
  fill_holes = TRUE,
  bands = FALSE
)
```

## Arguments

- streets:

  Street segments, or a \`loom\` built by \[streets_to_graph()\].

- center:

  An \`sf\` or \`sfc\` point.

- threshold:

  One or more maximum costs (metres when \`weight\` is segment length).

- method:

  \`"concave"\` (concave hull), \`"convex"\` (convex hull) or
  \`"buffer"\` (buffer around the reachable streets).

- ratio:

  Concave hull ratio (0 to 1, smaller is tighter), passed to
  \[sf::st_concave_hull()\].

- buffer:

  Buffer width for \`method = "buffer"\`.

- weight:

  Edge column used as cost.

- fill_holes:

  Remove interior holes (unreached blocks inside the catchment), so that
  bands nest cleanly.

- bands:

  If \`TRUE\`, return non-overlapping rings (each threshold minus the
  next smaller one), ready for choropleth maps.

## Value

An \`sf\` data frame with one polygon per threshold, ordered from the
largest threshold to the smallest, with \`threshold\`, \`method\` and
\`area\`.

## Examples

``` r
ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
iso <- isochrone(loomtown$streets, ctr, threshold = 500)
sf::st_area(iso)
#> 168333.3 [m^2]
rings <- isochrone(loomtown$streets, ctr, threshold = c(200, 400, 600),
                   method = "buffer", bands = TRUE)
rings[, c("threshold", "area")]
#> Simple feature collection with 3 features and 2 fields
#> Geometry type: GEOMETRY
#> Dimension:     XY
#> Bounding box:  xmin: 599975 ymin: 7099975 xmax: 600625 ymax: 7100525
#> Projected CRS: WGS 84 / UTM zone 35S
#>   threshold     area                       geometry
#> 1       600  60537.4 MULTIPOLYGON (((599975 7100...
#> 2       400 229731.4 POLYGON ((599975 7100100, 5...
#> 3       200  66693.9 POLYGON ((600175 7100100, 6...
```
