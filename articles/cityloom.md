# Getting started with cityloom

‘cityloom’ weaves the layers of a city (buildings, streets, zones,
points of interest, transit and flows) into graphs. Every builder
returns a `loom`: node layers stay as `sf` data frames and each relation
is an edge table, so the same tools work whether a graph has one layer
or many.

This vignette uses `loomtown`, a small synthetic town that ships with
the package, so nothing is downloaded.

``` r

library(cityloom)
names(loomtown)
#> [1] "buildings" "streets"   "zones"     "pois"      "stops"     "od"
```

## Proximity graphs

Points, lines or polygons can be linked by proximity. Polygons and lines
are represented by a point on their surface.

``` r

knn <- graph_knn(loomtown$pois, k = 4)
knn
#> <loom> homogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   node                40 nodes  (POINT)
#> Relations:
#>   node|knn|node                          102 edges
gab <- graph_gabriel(loomtown$pois)
rng <- graph_rng(loomtown$pois)
c(gabriel = nrow(loom_edges(gab)), rng = nrow(loom_edges(rng)))
#> gabriel     rng 
#>      69      44
```

The Gabriel and relative neighbourhood graphs are the two best known
members of the beta-skeleton family, available directly through
[`graph_beta_skeleton()`](https://rprodigest.github.io/cityloom/reference/proximity.md).
Distances can follow the street network instead of a straight line:

``` r

net_knn <- graph_knn(loomtown$pois, k = 3, metric = "network",
                     network = loomtown$streets)
summary(loom_edges(net_knn)$weight)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   48.25   99.14  167.82  158.52  197.74  354.41
```

## Polygons: contiguity and containment

``` r

zones <- graph_contiguity(loomtown$zones, rule = "rook", type = "zone")
sf::st_drop_geometry(loom_edges(zones))
#>   from to weight shared_length
#> 1    1  2    200           250
#> 2    1  4    250           200
#> 3    2  3    200           250
#> 4    2  5    250           200
#> 5    3  6    250           200
#> 6    4  5    200           250
#> 7    5  6    200           250
contain <- graph_containment(loomtown$zones, loomtown$buildings,
                             zone_type = "zone", feature_type = "building")
contain
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   zone                 6 nodes  (POLYGON)
#>   building           197 nodes  (POLYGON)
#> Relations:
#>   zone|contains|building                 197 edges
```

## Urban form: places and movement

[`graph_morphology()`](https://rprodigest.github.io/cityloom/reference/graph_morphology.md)
tessellates the buildings into cells cut by the street blocks, then
links cells to cells, street segments to street segments, and each cell
to the segments it fronts.

``` r

morph <- graph_morphology(loomtown$buildings, loomtown$streets)
morph
#> <loom> heterogeneous undirected spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   place              197 nodes  (POLYGON)
#>   movement            90 nodes  (LINESTRING)
#> Relations:
#>   place|touches|place                    392 edges
#>   movement|connects|movement             236 edges
#>   place|faces|movement                   413 edges
plot(morph)
```

![](cityloom_files/figure-html/morphology-1.png)

## Streets, isochrones and network filters

``` r

centre <- sf::st_centroid(sf::st_union(loomtown$streets))
iso <- isochrone(loomtown$streets, centre, threshold = 400)
plot(sf::st_geometry(loomtown$streets), col = "grey60")
plot(sf::st_geometry(iso), border = "#0072B2", lwd = 2, add = TRUE)
```

![](cityloom_files/figure-html/streets-1.png)

``` r

dual <- graph_dual(loomtown$streets)
table(round(loom_edges(dual)$angle))
#> 
#>   0  40  50  90 130 140 
#>  76   8  10 120  12  10
```

## Flows and transit

``` r

od <- graph_od(loomtown$od, loomtown$zones, zone_id = "zone_id",
               weight = "trips", threshold = 30)
sf::st_drop_geometry(loom_nodes(od))[, c("name", "outflow", "inflow")]
#>        name outflow inflow
#> 1 Riverside     135    135
#> 2    Market     138    138
#> 3   Hilltop      90     90
#> 4   Station     221    221
#> 5  Old Town     105    105
#> 6  Parkview     131    131

feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                              package = "cityloom"))
peak <- graph_gtfs(feed, date = "2026-03-02", start = "07:00:00",
                   end = "09:00:00", crs = 32735)
head(sf::st_drop_geometry(loom_edges(peak)))
#>   from to travel_time n_trips headway routes weight trips_per_hour
#> 1   S1 S2         120      12     600      A    120              6
#> 2   S2 S1         120      12     600      A    120              6
#> 3   S2 S3         120      12     600      A    120              6
#> 4   S3 S2         120      12     600      A    120              6
#> 5   S3 S4         120      12     600      A    120              6
#> 6   S3 S7         150       6    1200      B    150              3
```

## Centrality and accessibility

[`loom_centrality()`](https://rprodigest.github.io/cityloom/reference/loom_centrality.md)
scores every node, globally or within a cost radius (local centrality in
the sense of multiple centrality assessment), and
[`loom_accessibility()`](https://rprodigest.github.io/cityloom/reference/loom_accessibility.md)
counts or gravity-weights the opportunities each origin can reach.

``` r

net <- loom_centrality(streets_to_graph(loomtown$streets),
                       c("betweenness", "closeness"), radius = 300)
summary(loom_nodes(net)$betweenness_r300)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   1.167   6.000  13.667  15.797  22.333  41.000

bld <- loom_accessibility(loomtown$buildings, loomtown$pois, threshold = 400,
                          metric = "network", network = loomtown$streets)
summary(bld$access)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>    4.00   13.00   20.00   19.06   24.00   31.00
```

Isochrones accept several thresholds at once and can return nested
rings:

``` r

ctr <- sf::st_centroid(sf::st_union(loomtown$streets))
rings <- isochrone(loomtown$streets, ctr, threshold = c(200, 400, 600),
                   method = "buffer", bands = TRUE)
rings[, c("threshold", "area")]
#> Simple feature collection with 3 features and 2 fields
#> Geometry type: GEOMETRY
#> Dimension:     XY
#> Bounding box:  xmin: 599975 ymin: 7099975 xmax: 600625 ymax: 7100525
#> Projected CRS: WGS 84 / UTM zone 35S
#>   threshold     area                       geometry
#> 1       600  60537.4 MULTIPOLYGON (((599975 7100...
#> 2       400 229731.4 POLYGON ((599975 7100100, 5...
#> 3       200  66693.9 POLYGON ((600175 7100100, 6...
```

## Weaving layers together

Layers built separately can be woven into one heterogeneous graph and
tied together with proximity bridges.

``` r

city <- weave(morph, peak, poi = loomtown$pois)
city <- bridge_layers(city, k = 1, source_types = c("poi", "stop"),
                      target_types = "movement")
city
#> <loom> heterogeneous directed spatial graph
#> CRS: EPSG:32735
#> Node types:
#>   place              197 nodes  (POLYGON)
#>   movement            90 nodes  (LINESTRING)
#>   stop                 9 nodes  (POINT)
#>   poi                 40 nodes  (POINT)
#> Relations:
#>   place|touches|place                    392 edges
#>   movement|connects|movement             236 edges
#>   place|faces|movement                   413 edges
#>   stop|ride|stop                          16 edges
#>   poi|is_nearby|movement                  40 edges
#>   stop|is_nearby|movement                  9 edges
```

## Working with other packages

``` r

ig <- igraph::as.igraph(morph)
igraph::vcount(ig)
#> [1] 287
nb <- as_nb(zones)
class(nb)
#> [1] "nb"
```

A `loom` converts to ‘tidygraph’ with
[`tidygraph::as_tbl_graph()`](https://tidygraph.data-imaginist.com/reference/tbl_graph.html),
and back from ‘igraph’ with
[`loom_from_igraph()`](https://rprodigest.github.io/cityloom/reference/loom_from_igraph.md).
