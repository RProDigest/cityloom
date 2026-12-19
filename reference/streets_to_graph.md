# Turn street segments into a primal graph

Junctions (unique segment end points) become nodes and segments become
edges, with their length as \`weight\`. Segments are expected to be
noded, that is, to meet only at their end points.

## Usage

``` r
streets_to_graph(streets, directed = FALSE, tolerance = 1e-06)
```

## Arguments

- streets:

  An \`sf\` data frame of LINESTRING segments in a projected CRS.

- directed:

  Logical. If \`TRUE\`, each segment runs from its first to its last
  vertex.

- tolerance:

  Distance within which two end points count as one junction.

## Value

A \`loom\` with node type \`"junction"\` and relation
\`"junction\|street\|junction"\`. Segment attributes are kept on the
edges.

## Examples

``` r
g <- streets_to_graph(loomtown$streets)
g
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   junction            51 nodes  (POINT)
#> Relations:
#>   junction|street|junction                90 edges
```
