# Create a heterogeneous spatial graph

A \`loom\` holds typed node layers and typed relations in one object.
Each node layer is an \`sf\` data frame with a character \`node_id\`
column. Each relation is a data frame (usually \`sf\` with LINESTRING
geometry) with \`from\` and \`to\` columns that refer to \`node_id\`
values in its source and target node layers. Relations are named
\`"source\|relation\|target"\`, for example
\`"place\|faces\|movement"\`.

## Usage

``` r
loom(nodes, edges = list(), directed = FALSE)
```

## Arguments

- nodes:

  A named list of \`sf\` data frames, one per node type.

- edges:

  A named list of data frames, one per relation, named
  \`"source\|relation\|target"\`. Each needs \`from\` and \`to\`
  columns.

- directed:

  Logical. Whether relations are read as directed when the graph is
  converted or traversed. Relations between two different node types are
  always stored in one direction.

## Value

An object of class \`loom\`.

## Details

A graph with a single node layer and a single relation is homogeneous;
every graph builder in the package returns a \`loom\`, so homogeneous
and heterogeneous graphs share one set of tools.

## See also

\[loom_nodes()\], \[loom_edges()\], \[weave()\], \[as.igraph.loom()\],
\[loom_tensors()\].

## Examples

``` r
pts <- sf::st_as_sf(data.frame(x = c(0, 1, 2), y = c(0, 1, 0)),
                    coords = c("x", "y"), crs = 32735)
e <- data.frame(from = c("1", "2"), to = c("2", "3"))
g <- loom(list(stop = pts), list("stop|link|stop" = e))
g
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   stop                 3 nodes  (POINT)
#> Relations:
#>   stop|link|stop                           2 edges
```
