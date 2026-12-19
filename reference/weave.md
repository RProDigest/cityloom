# Weave graphs and layers into one heterogeneous graph

Combines several \`loom\` objects (and optionally extra node layers)
into one. Node types with the same name are merged; their \`node_id\`
values must not collide unless the layers are identical. Relations with
the same name are row-bound.

## Usage

``` r
weave(..., directed = FALSE)
```

## Arguments

- ...:

  \`loom\` objects, or named \`sf\` data frames to add as node types.

- directed:

  Logical; see \[loom()\].

## Value

A \`loom\`.

## Examples

``` r
a <- graph_knn(loomtown$pois, k = 3, type = "poi")
b <- graph_contiguity(loomtown$zones, type = "zone")
g <- weave(a, b)
g
#> <loom> heterogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   poi                 40 nodes  (POINT)
#>   zone                 6 nodes  (POLYGON)
#> Relations:
#>   poi|knn|poi                             78 edges
#>   zone|touches|zone                       11 edges
```
