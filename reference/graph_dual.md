# Build the dual (line) graph of a street network

Street segments become nodes and two segments are linked when they share
a junction. Each edge carries the deflection angle between the two
segments (0 for straight on, 90 for a right-angle turn), which supports
angular, space-syntax style analysis.

## Usage

``` r
graph_dual(streets, keep_lines = TRUE, tolerance = 1e-06)
```

## Arguments

- streets:

  An \`sf\` data frame of LINESTRING segments in a projected CRS.

- keep_lines:

  Keep the segment lines as node geometry (\`TRUE\`) or use a point on
  each segment (\`FALSE\`).

- tolerance:

  Distance within which two end points count as one junction.

## Value

A \`loom\` with node type \`"segment"\` and relation
\`"segment\|connects\|segment"\`; edges have \`weight\` (mean of the two
segment lengths) and \`angle\` (degrees).

## Examples

``` r
d <- graph_dual(loomtown$streets)
summary(loom_edges(d)$angle)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>    0.00    0.00   90.00   61.78   90.00  140.19 
```
