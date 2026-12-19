# Tensor-ready arrays in PyTorch Geometric layout

Converts a \`loom\` into plain R matrices laid out like a PyTorch
Geometric \`HeteroData\` object: a feature matrix \`x\` per node type
and a 2-row, zero-based \`edge_index\` (plus \`edge_attr\`) per
relation. Use the result with the 'torch' package, or write it out with
\[write_heterodata()\].

## Usage

``` r
loom_tensors(
  x,
  features = NULL,
  edge_features = NULL,
  coords = TRUE,
  scale = TRUE,
  na_value = 0
)
```

## Arguments

- x:

  A \`loom\`.

- features:

  Optional named list of column names per node type. By default all
  numeric columns (except ids) are used.

- edge_features:

  Optional named list of edge columns per relation. By default all
  numeric edge columns.

- coords:

  Add the representative point coordinates as features.

- scale:

  Standardise each feature column to mean 0 and sd 1.

- na_value:

  Value that replaces missing features.

## Value

A list with \`node_types\`, \`edge_types\`, \`x\` (named list of
matrices), \`node_id\` (named list), \`edge_index\` and \`edge_attr\`
(named lists keyed by relation), and \`y\`/\`split\` where present.

## Examples

``` r
g <- loom_featurise(graph_morphology(loomtown$buildings, loomtown$streets))
tt <- loom_tensors(g)
lapply(tt$x, dim)
#> $place
#> [1] 197  10
#> 
#> $movement
#> [1] 90  7
#> 
lapply(tt$edge_index, dim)
#> $`place|touches|place`
#> [1]   2 784
#> 
#> $`movement|connects|movement`
#> [1]   2 472
#> 
#> $`place|faces|movement`
#> [1]   2 413
#> 
```
