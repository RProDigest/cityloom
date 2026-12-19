# Keep the largest connected component

Treats all relations as undirected and keeps the nodes (of every type)
in the largest connected component.

## Usage

``` r
largest_component(x)
```

## Arguments

- x:

  A \`loom\`.

## Value

A \`loom\`.

## Examples

``` r
g <- graph_radius(loomtown$pois, radius = 120)
largest_component(g)
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                39 nodes  (POINT)
#> Relations:
#>   node|within|node                       101 edges
```
