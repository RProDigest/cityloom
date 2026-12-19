# Keep the part of a graph within a cost of a centre

Finds the node nearest to \`center\`, computes shortest-path costs over
the graph using an edge column as weight, and keeps nodes whose cost is
at most \`threshold\`, with the edges among them.

## Usage

``` r
graph_filter_distance(
  x,
  center,
  threshold,
  weight = "weight",
  start_type = NULL
)
```

## Arguments

- x:

  A \`loom\`, or street segments (converted with
  \[streets_to_graph()\]).

- center:

  An \`sf\` or \`sfc\` point (the first feature is used).

- threshold:

  Maximum cost.

- weight:

  Name of the numeric edge column to use as cost. Edges without it count
  as cost 0.

- start_type:

  Node type in which to look for the start node. Defaults to the first
  type.

## Value

A \`loom\`; each node layer gains a \`cost\` column.

## Examples

``` r
ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
sub <- graph_filter_distance(loomtown$streets, ctr, threshold = 400)
sub
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   junction            45 nodes  (POINT)
#> Relations:
#>   junction|street|junction                78 edges
```
