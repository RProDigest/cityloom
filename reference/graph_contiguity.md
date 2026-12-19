# Polygon contiguity graph

Links polygons that touch. Queen contiguity counts any shared boundary
point; rook contiguity needs a shared boundary line. Each edge records
the length of the shared boundary, which can weight the graph or filter
weak contacts with \`min_shared\`.

## Usage

``` r
graph_contiguity(
  x,
  rule = c("queen", "rook"),
  min_shared = 0,
  group_col = NULL,
  type = "node",
  id_col = NULL
)
```

## Arguments

- x:

  An \`sf\` data frame of POLYGON or MULTIPOLYGON features in a
  projected CRS.

- rule:

  \`"queen"\` or \`"rook"\`.

- min_shared:

  Minimum shared boundary length for an edge to be kept.

- group_col:

  Optional column; only polygons in the same group are linked.

- type:

  Node type name.

- id_col:

  Optional column holding unique node ids.

## Value

A \`loom\` with relation \`"\<type\>\|touches\|\<type\>"\`; edges carry
\`weight\` (distance between representative points) and
\`shared_length\`.

## Examples

``` r
g <- graph_contiguity(loomtown$zones, rule = "rook")
g
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                 6 nodes  (POLYGON)
#> Relations:
#>   node|touches|node                        7 edges
```
