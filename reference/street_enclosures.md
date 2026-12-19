# Street enclosures

Polygonises a street network, together with the edge of an optional
study area, into the blocks it encloses.

## Usage

``` r
street_enclosures(streets, limit = NULL)
```

## Arguments

- streets:

  Street segments in a projected CRS.

- limit:

  Optional polygon (\`sf\` or \`sfc\`) closing the study area. Defaults
  to a 50 m buffer around the convex hull of the streets.

## Value

An \`sf\` data frame of enclosure polygons with an \`enclosure_id\`.

## Examples

``` r
enc <- street_enclosures(loomtown$streets)
nrow(enc)
#> [1] 41
```
