# Rename node types or relations

Rename node types or relations

## Usage

``` r
loom_rename(x, types = NULL, relations = NULL)
```

## Arguments

- x:

  A \`loom\`.

- types:

  A named character vector, \`c(old = "new")\`, for node types.

- relations:

  A named character vector, \`c(old = "new")\`, for relation names (the
  middle part of a relation key).

## Value

A \`loom\`.

## Examples

``` r
g <- graph_knn(loomtown$pois, k = 2)
loom_rename(g, types = c(node = "poi"), relations = c(knn = "near"))
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   poi                 40 nodes  (POINT)
#> Relations:
#>   poi|near|poi                            58 edges
```
