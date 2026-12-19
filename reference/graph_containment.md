# Containment graph between zones and features

Links each zone polygon to the features that satisfy a spatial predicate
with it, for example buildings covered by a neighbourhood or stops
within a ward.

## Usage

``` r
graph_containment(
  zones,
  features,
  predicate = "covered_by",
  use_points = TRUE,
  zone_type = "zone",
  feature_type = "feature",
  zone_id = NULL,
  feature_id = NULL
)
```

## Arguments

- zones:

  An \`sf\` data frame of polygons.

- features:

  An \`sf\` data frame of any geometry type.

- predicate:

  A spatial predicate, given from the feature's side: \`"covered_by"\`
  (default), \`"within"\`, \`"intersects"\`. A point on each feature is
  tested when \`use_points = TRUE\`.

- use_points:

  Test a point on each feature instead of its full geometry, so each
  feature falls in at most one zone in a partition.

- zone_type, feature_type:

  Node type names.

- zone_id, feature_id:

  Optional id columns.

## Value

A directed \`loom\` with relation
\`"\<zone_type\>\|contains\|\<feature_type\>"\`.

## Examples

``` r
g <- graph_containment(loomtown$zones, loomtown$buildings,
                       zone_type = "zone", feature_type = "building")
g
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   zone                 6 nodes  (POLYGON)
#>   building           197 nodes  (POLYGON)
#> Relations:
#>   zone|contains|building                 197 edges
```
