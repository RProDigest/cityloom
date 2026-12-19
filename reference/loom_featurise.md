# Add geometric node features

Computes shape and size descriptors for every node layer, so graphs
carry informative node features before export to a graph neural network.

## Usage

``` r
loom_featurise(x, degree = TRUE)
```

## Arguments

- x:

  A \`loom\`.

- degree:

  Add per-relation degree columns.

## Value

The \`loom\` with feature columns added to each node layer.

## Details

\* Polygons: \`area\`, \`perimeter\`, \`compactness\` (4 pi area /
perimeter^2), \`elongation\` (short side / long side of the minimum
rotated rectangle) and \`orientation\` (degrees, 0 to 180, of its long
side). \* Lines: \`length\`, \`straightness\` (end-to-end distance /
length) and \`bearing\` (degrees, 0 to 180). \* All layers: \`degree\`
per relation, as \`deg\_\<relation\>\`.

## Examples

``` r
g <- loom_featurise(graph_contiguity(loomtown$zones))
head(sf::st_drop_geometry(loom_nodes(g)))
#>   zone_id      name population node_id  area perimeter compactness elongation
#> 1      z1 Riverside       1200       1 50000       900   0.7757019        0.8
#> 2      z2    Market        800       2 50000       900   0.7757019        0.8
#> 3      z3   Hilltop        950       3 50000       900   0.7757019        0.8
#> 4      z4   Station       1500       4 50000       900   0.7757019        0.8
#> 5      z5  Old Town        700       5 50000       900   0.7757019        0.8
#> 6      z6  Parkview       1100       6 50000       900   0.7757019        0.8
#>   orientation deg_touches
#> 1          90           3
#> 2          90           5
#> 3          90           3
#> 4          90           3
#> 5          90           5
#> 6          90           3
```
