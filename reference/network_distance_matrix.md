# Network distances between two sets of locations

Snaps each location to its nearest street junction and returns
shortest-path distances along the street network. The straight-line
snapping distance at each end can be added.

## Usage

``` r
network_distance_matrix(from, to = from, streets, add_snap = TRUE)
```

## Arguments

- from, to:

  \`sf\` objects of any geometry type (a point on each feature is used).
  \`to\` defaults to \`from\`.

- streets:

  Street segments, as in \[streets_to_graph()\].

- add_snap:

  Add the snapping distances to the network distance.

## Value

A numeric matrix with one row per \`from\` feature and one column per
\`to\` feature. Unreachable pairs are \`Inf\`.

## Examples

``` r
d <- network_distance_matrix(loomtown$pois[1:5, ], streets = loomtown$streets)
round(d)
#>      [,1] [,2] [,3] [,4] [,5]
#> [1,]   73  707  892  679  361
#> [2,]  707  140  325  312  394
#> [3,]  892  325  110  297  579
#> [4,]  679  312  297   85  367
#> [5,]  361  394  579  367   48
```
