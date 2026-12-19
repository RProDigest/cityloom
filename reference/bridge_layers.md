# Bridge node layers with proximity edges

Links every ordered pair of node layers (or the pairs you choose) with
directed \`"is_nearby"\` edges, using k nearest neighbours or a fixed
radius. This is the usual way to tie points of interest, stops,
buildings and street segments into one heterogeneous graph.

## Usage

``` r
bridge_layers(
  layers,
  method = c("knn", "radius"),
  k = 1,
  radius = NULL,
  source_types = NULL,
  target_types = NULL,
  relation = "is_nearby"
)
```

## Arguments

- layers:

  A named list of \`sf\` data frames, or a \`loom\` whose node layers
  are used (its existing relations are kept).

- method:

  \`"knn"\` or \`"radius"\`.

- k:

  Neighbours per source feature when \`method = "knn"\`.

- radius:

  Distance for \`method = "radius"\`.

- source_types, target_types:

  Which types to link from and to. Default: all types; a type is never
  bridged to itself.

- relation:

  Relation name for the new edges.

## Value

A \`loom\`.

## Examples

``` r
g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 2)
g
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   poi                 40 nodes  (POINT)
#>   stop                 9 nodes  (POINT)
#> Relations:
#>   poi|is_nearby|stop                      80 edges
#>   stop|is_nearby|poi                      18 edges
```
