# Add edges between nodes reachable within a cost band

Links nodes of one type when the shortest path between them, through the
chosen relations, costs between \`min_threshold\` and \`threshold\`. Use
it for "within 15 minutes by transit" or "within 800 m along streets"
relations.

## Usage

``` r
add_metapath_by_cost(
  x,
  endpoint_type,
  threshold,
  weight = "weight",
  min_threshold = 0,
  relations = NULL,
  name = "reachable"
)
```

## Arguments

- x:

  A \`loom\`.

- endpoint_type:

  Node type to link.

- threshold:

  Maximum cost.

- weight:

  Edge column used as cost.

- min_threshold:

  Minimum cost.

- relations:

  Relations that may be traversed: keys, or relation names (a name
  selects every relation that carries it). Default: all.

- name:

  Name of the new relation.

## Value

The \`loom\` with relation \`"\<type\>\|\<name\>\|\<type\>"\`; edges
carry the path cost as \`weight\`.

## Examples

``` r
g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 1)
g <- weave(g, graph_delaunay(loomtown$stops, type = "stop"))
g <- add_metapath_by_cost(g, "poi", threshold = 300)
loom_relations(g)
#>             relation source      name target n_edges
#> 1 poi|is_nearby|stop    poi is_nearby   stop      40
#> 2 stop|is_nearby|poi   stop is_nearby    poi       9
#> 3 stop|delaunay|stop   stop  delaunay   stop      20
#> 4  poi|reachable|poi    poi reachable    poi     196
```
