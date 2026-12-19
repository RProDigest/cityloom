# Accessibility to opportunities

For each origin, sums the opportunities (destinations, optionally
weighted by a value column) that can be reached, discounted by travel
cost. Costs are straight-line, city-block or along a street network.

## Usage

``` r
loom_accessibility(
  origins,
  destinations,
  threshold = NULL,
  decay = c("cumulative", "exponential", "gaussian", "power"),
  beta = NULL,
  value = NULL,
  metric = c("euclidean", "manhattan", "network"),
  network = NULL,
  name = "access"
)
```

## Arguments

- origins, destinations:

  \`sf\` objects (a point on each feature is used).

- threshold:

  Maximum cost. Required for \`decay = "cumulative"\`.

- decay:

  Decay function (see Details).

- beta:

  Decay parameter for the non-cumulative forms.

- value:

  Optional column of \`destinations\` holding opportunity sizes (for
  example jobs or floor area). Each destination counts 1 otherwise.

- metric:

  \`"euclidean"\`, \`"manhattan"\` or \`"network"\`.

- network:

  Street segments, needed when \`metric = "network"\`.

- name:

  Name of the output column.

## Value

\`origins\` with the accessibility column and \`\<name\>\_nearest\`, the
cost to the nearest destination.

## Details

Decay functions of cost \`d\`: \* \`"cumulative"\`: 1 if \`d \<=
threshold\`, else 0 (count within reach). \* \`"exponential"\`: \`exp(-d
/ beta)\`. \* \`"gaussian"\`: \`exp(-0.5 \* (d / beta)^2)\`. \*
\`"power"\`: \`d^(-beta)\` (with \`d\` floored at 1).

For the decaying forms, \`threshold\` (if given) still caps the cost
considered.

## References

Hansen, W. G. (1959). How accessibility shapes land use. \*Journal of
the American Institute of Planners\*, 25(2), 73–76.
[doi:10.1080/01944365908978307](https://doi.org/10.1080/01944365908978307)

## Examples

``` r
# points of interest within 400 m along the streets of each building
b <- loom_accessibility(loomtown$buildings, loomtown$pois, threshold = 400,
                        metric = "network", network = loomtown$streets)
summary(b$access)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>    4.00   13.00   20.00   19.06   24.00   31.00 
# gravity-type access to transit stops
z <- loom_accessibility(loomtown$zones, loomtown$stops,
                        decay = "exponential", beta = 250)
z[, c("access", "access_nearest")]
#> Simple feature collection with 6 features and 2 fields
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 6e+05 ymin: 7100000 xmax: 600600 ymax: 7100500
#> Projected CRS: WGS 84 / UTM zone 35S
#>     access access_nearest                       geometry
#> 1 3.405505       83.81527 POLYGON ((6e+05 7100000, 60...
#> 2 3.550257      122.57651 POLYGON ((600200 7100000, 6...
#> 3 2.828850      182.00275 POLYGON ((600400 7100000, 6...
#> 4 3.174532       90.13878 POLYGON ((6e+05 7100250, 60...
#> 5 3.927507      122.57651 POLYGON ((600200 7100250, 6...
#> 6 3.931226       83.81527 POLYGON ((600400 7100250, 6...
```
