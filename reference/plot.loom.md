# Plot a loom

Draws node layers and relations with base graphics, one colour per node
type (Okabe-Ito palette) and grey edges.

## Usage

``` r
# S3 method for class 'loom'
plot(
  x,
  types = NULL,
  relations = NULL,
  col = NULL,
  edge_col = "grey55",
  legend = TRUE,
  ...
)
```

## Arguments

- x:

  A \`loom\`.

- types:

  Node types to draw. Default: all.

- relations:

  Relations to draw (keys or unique names). Default: all.

- col:

  Optional named vector of colours per node type.

- edge_col:

  Edge colour.

- legend:

  Draw a legend.

- ...:

  Passed to \[plot()\] for the first layer.

## Value

\`x\`, invisibly.

## Examples

``` r
plot(graph_morphology(loomtown$buildings, loomtown$streets))
```
