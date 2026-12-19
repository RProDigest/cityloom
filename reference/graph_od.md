# Origin-destination flow graph

Turns flows between zones (commuting, migration, bike share, mobile
network OD estimates) into a spatial graph. Flows can come as an edge
list or a square matrix.

## Usage

``` r
graph_od(
  od,
  zones,
  zone_id,
  from = "from",
  to = "to",
  weight = "weight",
  threshold = NULL,
  directed = TRUE,
  self_loops = FALSE,
  geometry = TRUE
)
```

## Arguments

- od:

  A data frame edge list, or a square matrix/data frame whose row and
  column names are zone ids (or, unnamed, in the order of \`zones\`).

- zones:

  An \`sf\` data frame of zones (polygons or points).

- zone_id:

  Column in \`zones\` with unique ids.

- from, to:

  Origin and destination columns of an edge list.

- weight:

  Flow column(s) of an edge list. The first is the canonical \`weight\`.

- threshold:

  Keep flows at or above this value (applied after reciprocal flows are
  summed when \`directed = FALSE\`). By default flows must be greater
  than zero.

- directed:

  Keep direction (\`TRUE\`) or sum reciprocal flows.

- self_loops:

  Keep flows within a zone.

- geometry:

  Draw straight lines between zone points.

## Value

A \`loom\` with node type \`"zone"\` and relation
\`"zone\|flow\|zone"\`. Nodes gain \`outflow\`, \`inflow\` and
\`net_flow\` columns.

## Examples

``` r
g <- graph_od(loomtown$od, loomtown$zones, zone_id = "zone_id",
              weight = "trips", threshold = 20)
g
#> <loom> homogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   zone                 6 nodes  (POLYGON)
#> Relations:
#>   zone|flow|zone                          30 edges
```
