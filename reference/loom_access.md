# Access node layers and relations of a loom

Access node layers and relations of a loom

## Usage

``` r
loom_nodes(x, type = NULL)

loom_edges(x, relation = NULL)

loom_types(x)

loom_relations(x)
```

## Arguments

- x:

  A \`loom\`.

- type:

  A node type. If \`NULL\` and the graph has one node type, that layer
  is returned; otherwise the whole list.

- relation:

  A relation name or a unique part of one (for example \`"faces"\`). If
  \`NULL\` and the graph has one relation, it is returned; otherwise the
  whole list.

## Value

An \`sf\` data frame, a data frame, or a named list of them.

## Examples

``` r
g <- graph_delaunay(loomtown$pois)
loom_types(g)
#> [1] "node"
loom_relations(g)
#>             relation source     name target n_edges
#> 1 node|delaunay|node   node delaunay   node     106
head(loom_edges(g))
#> Simple feature collection with 6 features and 3 fields
#> Geometry type: LINESTRING
#> Dimension:     XY
#> Bounding box:  xmin: 600005.6 ymin: 7100120 xmax: 600106.3 ymax: 7100464
#> Projected CRS: WGS 84 / UTM zone 35S
#>   from to    weight                       geometry
#> 1    7 25 270.12355 LINESTRING (600008.7 710039...
#> 2   25 30 130.44934 LINESTRING (600005.6 710012...
#> 3    7 30 158.07329 LINESTRING (600008.7 710039...
#> 4   30 33  77.87725 LINESTRING (600057.4 710023...
#> 5    7 33 132.62359 LINESTRING (600008.7 710039...
#> 6    1 33 164.55578 LINESTRING (600093.7 710046...
```
