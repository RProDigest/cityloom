# Add metapath edges

Composes a sequence of relations into new edges between the first and
last node types, for example \`poi -\> is_nearby -\> movement -\>
connects -\> movement -\> is_nearby -\> poi\`. Typed sparse adjacency
matrices are multiplied, so the result is exact: each new edge records
how many distinct walks link the pair (\`n_paths\`) and, if
\`edge_attr\` is given, the total or mean of that attribute summed along
the walks.

## Usage

``` r
add_metapath(
  x,
  sequence,
  name = "metapath",
  edge_attr = NULL,
  agg = c("mean", "sum"),
  drop_self = TRUE
)
```

## Arguments

- x:

  A \`loom\`.

- sequence:

  A list of steps. Each step is a relation key, a unique relation name,
  or a \`c(src, rel, dst)\` triple; a triple whose reverse is stored is
  walked backwards.

- name:

  Name of the new relation. Defaults to \`"metapath"\`.

- edge_attr:

  Optional numeric edge column (present on every step) to accumulate
  along walks, such as \`"weight"\`.

- agg:

  \`"mean"\` (mean over walks of the summed attribute) or \`"sum"\`
  (total over all walks).

- drop_self:

  Drop edges from a node to itself when the path starts and ends on the
  same type.

## Value

The \`loom\` with the new relation added. Edges carry \`weight\`
(\`n_paths\`, or the aggregated attribute when \`edge_attr\` is given)
and straight-line geometry.

## Examples

``` r
g <- bridge_layers(list(poi = loomtown$pois, stop = loomtown$stops), k = 1,
                   source_types = "poi", target_types = "stop")
g <- add_metapath(g, list(c("poi", "is_nearby", "stop"),
                          c("stop", "is_nearby", "poi")),
                  name = "shares_stop")
g
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   poi                 40 nodes  (POINT)
#>   stop                 9 nodes  (POINT)
#> Relations:
#>   poi|is_nearby|stop                      40 edges
#>   poi|shares_stop|poi                    168 edges
```
