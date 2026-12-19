# Spatially blocked train, validation and test split

Assigns the nodes of one type to \`"train"\`, \`"val"\` and \`"test"\`
by square spatial blocks rather than at random. Neighbouring nodes then
share a split, which limits the spatial leakage that makes random splits
over-optimistic for urban graph models. Blocks are ordered at random, so
call \[set.seed()\] first for a reproducible split.

## Usage

``` r
loom_split(x, type = NULL, prop = c(0.7, 0.15, 0.15), block_size = NULL)
```

## Arguments

- x:

  A \`loom\`.

- type:

  Node type to split. Defaults to the first type.

- prop:

  Proportions for train, validation and test.

- block_size:

  Side of the square blocks in map units. Defaults to one fifth of the
  layer's larger extent.

## Value

The \`loom\` with \`split\` (character) and \`block\` (integer) columns
on that node type.

## Examples

``` r
set.seed(42)
g <- loom_split(graph_knn(loomtown$buildings, k = 4))
table(loom_nodes(g)$split)
#> 
#>  test train   val 
#>    33   134    30 
```
