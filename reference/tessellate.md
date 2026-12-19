# Morphological tessellation

Splits space into one cell per building: the Voronoi diagram of points
sampled along slightly shrunk building outlines, dissolved by building
(Fleischmann et al. 2020). With \`enclosures\`, cells are also cut by
the street blocks, so no cell crosses a street (enclosed tessellation).

## Usage

``` r
tessellate(
  buildings,
  limit = NULL,
  enclosures = NULL,
  segment = 2,
  shrink = 0.4,
  id_col = NULL
)
```

## Arguments

- buildings:

  An \`sf\` data frame of building polygons in a projected CRS.

- limit:

  Optional polygon bounding the tessellation. Defaults to a 100 m buffer
  around the buildings.

- enclosures:

  Optional enclosure polygons, for example from \[street_enclosures()\].

- segment:

  Spacing (map units) of the points sampled along outlines.

- shrink:

  Inward buffer applied to outlines before sampling, so that touching
  buildings still get separate cells.

- id_col:

  Optional building id column. Defaults to a \`building_id\` column when
  there is one, otherwise row numbers.

## Value

An \`sf\` data frame of cells with \`building_id\` (and \`enclosure_id\`
when enclosures are given) and the building attributes.

## References

Fleischmann, M., Feliciotti, A., Romice, O. and Porta, S. (2020)
Morphological tessellation as a way of partitioning space. \*Computers,
Environment and Urban Systems\*, 80, 101441.

## Examples

``` r
cells <- tessellate(loomtown$buildings[1:40, ])
plot(sf::st_geometry(cells))
```
