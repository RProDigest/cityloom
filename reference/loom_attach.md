# Attach values to the nodes of one type

Adds columns to a node layer in node order, the order used by
\[loom_tensors()\] and \[write_heterodata()\]. Use it to bring model
predictions or embeddings computed in Python back onto the map.

## Usage

``` r
loom_attach(x, type, values, name = "value")
```

## Arguments

- x:

  A \`loom\`.

- type:

  Node type.

- values:

  A vector, matrix or data frame with one row per node, or the path to a
  \`.npy\` file (read with \[read_npy()\]).

- name:

  Column name, or a prefix when \`values\` has several columns.

## Value

The \`loom\` with the new column(s).

## Examples

``` r
g <- graph_contiguity(loomtown$zones, type = "zone")
emb <- matrix(stats::rnorm(nrow(loomtown$zones) * 2), ncol = 2)
g <- loom_attach(g, "zone", emb, name = "emb")
names(loom_nodes(g))
#> [1] "zone_id"    "name"       "population" "geometry"   "node_id"   
#> [6] "emb_1"      "emb_2"     
```
