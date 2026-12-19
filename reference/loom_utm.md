# Project longitude/latitude data to its local UTM zone

Chooses the UTM zone of the data's centre and transforms to it, so that
distances and areas are in metres. Projected data is returned unchanged.

## Usage

``` r
loom_utm(x)
```

## Arguments

- x:

  An \`sf\` or \`sfc\` object.

## Value

\`x\`, projected.

## Examples

``` r
p <- sf::st_sfc(sf::st_point(c(28.04, -26.20)), crs = 4326)
sf::st_crs(loom_utm(p))$epsg
#> [1] 32735
```
