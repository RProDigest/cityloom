# Subset a loom by node ids

Keeps the given nodes of each type and the edges whose both ends are
kept. Types not named in \`keep\` are kept whole.

## Usage

``` r
loom_subset(x, keep, drop_empty = FALSE)
```

## Arguments

- x:

  A \`loom\`.

- keep:

  A named list of character \`node_id\` vectors, one per type.

- drop_empty:

  Drop node types that end up with no nodes.

## Value

A \`loom\`.

## Examples

``` r
g <- graph_delaunay(loomtown$pois)
loom_subset(g, list(node = c("1", "2", "3", "4")))
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                 4 nodes  (POINT)
#> Relations:
#>   node|delaunay|node                       1 edges
```
