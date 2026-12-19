# Morphological graph of places and movement

Builds the heterogeneous urban-form graph of buildings (as tessellation
cells, the "place" layer) and street segments (the "movement" layer),
with three relations:

## Usage

``` r
graph_morphology(
  buildings,
  streets,
  center = NULL,
  distance = NULL,
  rule = c("queen", "rook"),
  enclosed = TRUE,
  tolerance = 1,
  max_access = 100,
  segment = 2,
  shrink = 0.4,
  building_id = NULL
)
```

## Arguments

- buildings:

  Building polygons, projected CRS.

- streets:

  Street segments, same CRS.

- center:

  Optional point; with \`distance\`, keeps the streets within that
  network distance and the buildings near them.

- distance:

  Network distance from \`center\`.

- rule:

  Contiguity rule for cells, \`"queen"\` or \`"rook"\`.

- enclosed:

  Cut cells by street enclosures (recommended).

- tolerance:

  Distance within which a cell counts as fronting a segment.

- max_access:

  Largest distance for the nearest-segment fallback.

- segment, shrink:

  Passed to \[tessellate()\].

- building_id:

  Optional building id column (see \[tessellate()\]).

## Value

A \`loom\` with node types \`"place"\` and \`"movement"\`.

## Details

\* \`place\|touches\|place\`: adjacent cells (queen or rook contiguity);
\* \`movement\|connects\|movement\`: segments sharing a junction, with
the deflection angle; \* \`place\|faces\|movement\`: each cell to the
street segments it fronts (within \`tolerance\`), or to its nearest
segment within \`max_access\`.

Optionally the study area is cut to the streets within a network
distance of a centre point.

## Examples

``` r
g <- graph_morphology(loomtown$buildings, loomtown$streets)
g
#> <loom> heterogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   place              197 nodes  (POLYGON)
#>   movement            90 nodes  (LINESTRING)
#> Relations:
#>   place|touches|place                    392 edges
#>   movement|connects|movement             236 edges
#>   place|faces|movement                   413 edges
```
