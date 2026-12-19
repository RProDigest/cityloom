# Proximity graphs

Build a homogeneous graph over the features of one layer. Polygons and
lines are represented by a point on their surface.

## Usage

``` r
graph_knn(
  x,
  k = 5,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  target = NULL,
  mutual = FALSE,
  type = "node",
  target_type = "target",
  id_col = NULL
)

graph_delaunay(
  x,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)

graph_beta_skeleton(
  x,
  beta = 1,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)

graph_gabriel(
  x,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)

graph_rng(
  x,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)

graph_emst(
  x,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)

graph_radius(
  x,
  radius,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  target = NULL,
  type = "node",
  target_type = "target",
  id_col = NULL
)

graph_waxman(
  x,
  beta,
  r0,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  type = "node",
  id_col = NULL
)
```

## Arguments

- x:

  An \`sf\` data frame (points, lines or polygons) in a projected CRS.

- k:

  Number of neighbours.

- metric:

  \`"euclidean"\`, \`"manhattan"\` or \`"network"\`.

- network:

  Street segments, needed when \`metric = "network"\`.

- target:

  Optional second \`sf\` layer. When given, \`graph_knn()\` and
  \`graph_radius()\` link each feature of \`x\` to features of
  \`target\`, returning a heterogeneous directed graph.

- mutual:

  For \`graph_knn()\`, keep only pairs that are in each other's \`k\`
  nearest neighbours.

- type:

  Node type name.

- target_type:

  Node type name for \`target\`.

- id_col:

  Optional column holding unique node ids.

- beta:

  For \`graph_beta_skeleton()\`, the lune parameter (\>= 1). For
  \`graph_waxman()\`, the overall link probability (0 to 1\].

- radius:

  Distance threshold.

- r0:

  Distance-decay range for \`graph_waxman()\`.

## Value

A \`loom\`. Edges carry \`weight\` (distance); \`graph_knn()\` also adds
the neighbour \`rank\`.

## Details

\* \`graph_knn()\` links each feature to its \`k\` nearest neighbours.
\* \`graph_delaunay()\` uses the Delaunay triangulation. \*
\`graph_gabriel()\` keeps Delaunay edges whose diametral circle holds no
other point. \* \`graph_rng()\` gives the relative neighbourhood graph.
\* \`graph_beta_skeleton()\` generalises both: \`beta = 1\` is Gabriel,
\`beta = 2\` is the relative neighbourhood graph (lune-based, \`beta \>=
1\`). \* \`graph_emst()\` gives the Euclidean minimum spanning tree. \*
\`graph_radius()\` links all pairs within \`radius\` (a Gilbert disc
graph). \* \`graph_waxman()\` links pairs at random with probability
\`beta \* exp(-d / r0)\`; call \[set.seed()\] first for a reproducible
graph.

Topology is always found in the plane. The \`metric\` sets the edge
\`weight\`: straight-line (\`"euclidean"\`), city-block
(\`"manhattan"\`) or shortest path along \`network\` (\`"network"\`).
For \`graph_knn()\` and \`graph_radius()\` the metric also decides which
neighbours qualify.

## Examples

``` r
g <- graph_knn(loomtown$pois, k = 4)
g
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                40 nodes  (POINT)
#> Relations:
#>   node|knn|node                          102 edges
graph_gabriel(loomtown$pois)
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                40 nodes  (POINT)
#> Relations:
#>   node|gabriel|node                       69 edges
graph_beta_skeleton(loomtown$pois, beta = 1.5)
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                40 nodes  (POINT)
#> Relations:
#>   node|beta_skeleton|node                 51 edges
set.seed(1)
graph_waxman(loomtown$pois, beta = 0.6, r0 = 150)
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                40 nodes  (POINT)
#> Relations:
#>   node|waxman|node                        94 edges
graph_knn(loomtown$pois, k = 1, target = loomtown$stops,
          type = "poi", target_type = "stop")
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   poi                 40 nodes  (POINT)
#>   stop                 9 nodes  (POINT)
#> Relations:
#>   poi|knn|stop                            40 edges
```
