# Clip a loom to an area

Keeps nodes whose representative point lies in \`area\`, and the edges
among them. With \`keep_neighbours = TRUE\`, nodes one edge outside the
area are kept too, which avoids cutting edges at the boundary.

## Usage

``` r
clip_loom(x, area, keep_neighbours = FALSE)
```

## Arguments

- x:

  A \`loom\`.

- area:

  An \`sf\` or \`sfc\` polygon.

- keep_neighbours:

  Keep first-order neighbours outside the area.

## Value

A \`loom\`.

## Examples

``` r
g <- graph_delaunay(loomtown$buildings)
area <- loomtown$zones[1, ]
clip_loom(g, area)
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                26 nodes  (POLYGON)
#> Relations:
#>   node|delaunay|node                      61 edges
```
