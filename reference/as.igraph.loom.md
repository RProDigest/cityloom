# Convert a loom to igraph

Every node becomes a vertex named \`"\<type\>:\<node_id\>"\` with
\`node_type\`, \`node_id\`, \`x\`, \`y\` and its attributes; every edge
keeps its relation and attributes. Geometries can be kept as WKT so that
\[loom_from_igraph()\] rebuilds the exact \`sf\` layers.

## Usage

``` r
# S3 method for class 'loom'
as.igraph(x, weight = "weight", keep_geometry = TRUE, directed = NULL, ...)
```

## Arguments

- x:

  A \`loom\`.

- weight:

  Edge column copied to the igraph \`weight\` attribute.

- keep_geometry:

  Store node and edge geometries as WKT attributes.

- directed:

  Override the graph's direction. By default a graph whose relations are
  all between two node types, or that is flagged directed, becomes a
  directed igraph.

- ...:

  Unused.

## Value

An \`igraph\` object.

## Examples

``` r
g <- igraph::as.igraph(graph_delaunay(loomtown$pois))
igraph::components(g)$no
#> [1] 1
```
