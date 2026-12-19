# Rebuild a loom from igraph

Inverse of \[as.igraph.loom()\]. Needs the vertex attributes
\`node_type\` and \`node_id\`, and either \`wkt\` or \`x\`/\`y\` for
geometry. Edges need a \`relation\` attribute (otherwise all edges get
the relation \`"edge"\`).

## Usage

``` r
loom_from_igraph(g, crs = sf::NA_crs_)
```

## Arguments

- g:

  An \`igraph\` object.

- crs:

  CRS of the geometries.

## Value

A \`loom\`.

## Examples

``` r
g0 <- graph_contiguity(loomtown$zones)
g1 <- loom_from_igraph(igraph::as.igraph(g0), crs = sf::st_crs(g0$nodes[[1]]))
g1
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                 6 nodes  (POLYGON)
#> Relations:
#>   node|touches|node                       11 edges
```
