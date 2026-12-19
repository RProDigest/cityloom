# Node centrality, global or within a radius

Computes centrality measures over the whole \`loom\` (all node types and
relations together) and adds them as columns to the node layers. With
\`radius\`, betweenness, closeness and harmonic centrality are computed
locally: only paths whose cost is at most \`radius\` are counted, as in
multiple centrality assessment of street networks (Porta et al., 2006).

## Usage

``` r
loom_centrality(
  x,
  measures = c("degree", "betweenness", "closeness"),
  weight = "weight",
  radius = NULL,
  normalized = FALSE,
  types = NULL
)
```

## Arguments

- x:

  A \`loom\`, or street segments (converted with
  \[streets_to_graph()\]).

- measures:

  Character vector of measures (see Details).

- weight:

  Edge column used as path cost (and summed for \`"strength"\`). Missing
  values count as 0. Use \`NULL\` for unweighted (hop count) centrality.
  Eigenvector and PageRank centrality always use the unweighted
  structure, because \`weight\` is usually a cost rather than a
  connection strength.

- radius:

  Optional cost cut-off for local centrality, in the units of \`weight\`
  (hops if \`weight = NULL\`).

- normalized:

  Normalise betweenness, closeness and harmonic centrality.

- types:

  Node types to receive the columns. Defaults to all types.

## Value

The \`loom\` with one new column per measure on each node layer in
\`types\`. When \`radius\` is set, local measures are suffixed
\`\_r\<radius\>\`.

## Details

Measures: \* \`"degree"\`: number of incident edges; \`"strength"\`: sum
of \`weight\`. \* \`"betweenness"\`: shortest paths passing through the
node. \* \`"closeness"\`: inverse mean cost to reachable nodes. \*
\`"harmonic"\`: sum of inverse costs to other nodes (robust on
disconnected graphs). \* \`"eigenvector"\` and \`"pagerank"\`: spectral
importance (\`radius\` is ignored).

## References

Porta, S., Crucitti, P. and Latora, V. (2006). The network analysis of
urban streets: a primal approach. \*Environment and Planning B\*, 33(5),
705–725. [doi:10.1068/b32045](https://doi.org/10.1068/b32045)

## Examples

``` r
g <- streets_to_graph(loomtown$streets)
g <- loom_centrality(g, c("degree", "betweenness", "closeness"))
head(loom_nodes(g)[, c("node_id", "degree", "betweenness", "closeness")])
#> Simple feature collection with 6 features and 4 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 6e+05 ymin: 7100000 xmax: 600100 ymax: 7100400
#> Projected CRS: WGS 84 / UTM zone 35S
#>   node_id degree betweenness    closeness               geometry
#> 1       1      3    3.369625 4.440281e-05  POINT (6e+05 7100000)
#> 2       2      3   14.952056 4.699548e-05  POINT (6e+05 7100100)
#> 3       3      3   26.501082 4.748011e-05  POINT (6e+05 7100200)
#> 4       4      3   32.246501 4.541661e-05  POINT (6e+05 7100300)
#> 5       5      3   26.680736 4.115519e-05  POINT (6e+05 7100400)
#> 6       6      3   18.529654 4.832216e-05 POINT (600100 7100000)
# local betweenness within 300 m of street distance
g <- loom_centrality(g, "betweenness", radius = 300)
summary(loom_nodes(g)$betweenness_r300)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   1.167   6.000  13.667  15.797  22.333  41.000 
```
