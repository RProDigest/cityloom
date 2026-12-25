# cityloom

**Weave urban data into heterogeneous spatial graphs.**

‘cityloom’ turns buildings, streets, zones, points of interest, transit
feeds and origin-destination flows into typed graphs for network
analysis and graph machine learning. Every builder returns a `loom`:
node layers stay as `sf` data frames and each relation is an edge table,
so you can weave layers together, compose metapaths and export to
‘igraph’, ‘tidygraph’, ‘spdep’ or PyTorch Geometric.

## Installation

``` r

# from CRAN, once released
# install.packages("cityloom")

# development version from GitHub
# remotes::install_github("RProDigest/cityloom")
```

## A first graph

``` r

library(cityloom)

# buildings as tessellation cells + street segments, three relations
g <- graph_morphology(loomtown$buildings, loomtown$streets)
g
#> <loom> heterogeneous undirected spatial graph
#> Node types:
#>   place              197 nodes  (POLYGON)
#>   movement            90 nodes  (LINESTRING)
#> Relations:
#>   place|touches|place                    392 edges
#>   movement|connects|movement             236 edges
#>   place|faces|movement                   413 edges

# add points of interest, bridge them to streets, compose a metapath
g <- weave(g, poi = loomtown$pois) |>
  bridge_layers(k = 1, source_types = "poi", target_types = "movement") |>
  add_metapath(list(c("poi", "is_nearby", "movement"),
                    c("movement", "connects", "movement"),
                    c("movement", "is_nearby", "poi")),
               name = "street_link", edge_attr = "weight")

# features, a spatially blocked split, and files PyTorch Geometric can load
set.seed(1)
g <- loom_featurise(g) |> loom_split(type = "place")
write_heterodata(g, "loomtown_pyg")
```

## What it does

| Area | Functions |
|----|----|
| Graph object | [`loom()`](https://rprodigest.github.io/cityloom/reference/loom.md), [`weave()`](https://rprodigest.github.io/cityloom/reference/weave.md), [`loom_nodes()`](https://rprodigest.github.io/cityloom/reference/loom_access.md), [`loom_edges()`](https://rprodigest.github.io/cityloom/reference/loom_access.md), [`loom_relations()`](https://rprodigest.github.io/cityloom/reference/loom_access.md), [`loom_subset()`](https://rprodigest.github.io/cityloom/reference/loom_subset.md), [`loom_rename()`](https://rprodigest.github.io/cityloom/reference/loom_rename.md), [`plot()`](https://rdrr.io/r/graphics/plot.default.html) |
| Proximity | [`graph_knn()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_delaunay()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_gabriel()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_rng()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_beta_skeleton()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_emst()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_radius()`](https://rprodigest.github.io/cityloom/reference/proximity.md), [`graph_waxman()`](https://rprodigest.github.io/cityloom/reference/proximity.md) (Euclidean, Manhattan or street-network distance) |
| Polygons | [`graph_contiguity()`](https://rprodigest.github.io/cityloom/reference/graph_contiguity.md) (queen/rook, shared boundary length), [`graph_containment()`](https://rprodigest.github.io/cityloom/reference/graph_containment.md) |
| Layers | [`bridge_layers()`](https://rprodigest.github.io/cityloom/reference/bridge_layers.md) (kNN or radius between every pair of node types) |
| Urban form | [`tessellate()`](https://rprodigest.github.io/cityloom/reference/tessellate.md), [`street_enclosures()`](https://rprodigest.github.io/cityloom/reference/street_enclosures.md), [`graph_morphology()`](https://rprodigest.github.io/cityloom/reference/graph_morphology.md) |
| Streets | [`streets_to_graph()`](https://rprodigest.github.io/cityloom/reference/streets_to_graph.md), [`graph_dual()`](https://rprodigest.github.io/cityloom/reference/graph_dual.md) (deflection angles), [`network_distance_matrix()`](https://rprodigest.github.io/cityloom/reference/network_distance_matrix.md), [`graph_filter_distance()`](https://rprodigest.github.io/cityloom/reference/graph_filter_distance.md), [`isochrone()`](https://rprodigest.github.io/cityloom/reference/isochrone.md) |
| Flows | [`graph_od()`](https://rprodigest.github.io/cityloom/reference/graph_od.md) (edge list or matrix, thresholds, net flows) |
| Transit | [`read_gtfs()`](https://rprodigest.github.io/cityloom/reference/read_gtfs.md), [`graph_gtfs()`](https://rprodigest.github.io/cityloom/reference/graph_gtfs.md) (travel time, trips, headway, routes per link, by day and time window), [`gtfs_od_pairs()`](https://rprodigest.github.io/cityloom/reference/gtfs_od_pairs.md), [`write_gtfs()`](https://rprodigest.github.io/cityloom/reference/write_gtfs.md) |
| Network analysis | [`loom_centrality()`](https://rprodigest.github.io/cityloom/reference/loom_centrality.md) (degree, strength, betweenness, closeness, harmonic, eigenvector, PageRank; global or within a radius), [`loom_accessibility()`](https://rprodigest.github.io/cityloom/reference/loom_accessibility.md) (cumulative or gravity decay) |
| Metapaths | [`add_metapath()`](https://rprodigest.github.io/cityloom/reference/add_metapath.md) (exact walk counts and mean costs), [`add_metapath_by_cost()`](https://rprodigest.github.io/cityloom/reference/add_metapath_by_cost.md) |
| Machine learning | [`loom_featurise()`](https://rprodigest.github.io/cityloom/reference/loom_featurise.md), [`loom_split()`](https://rprodigest.github.io/cityloom/reference/loom_split.md), [`loom_tensors()`](https://rprodigest.github.io/cityloom/reference/loom_tensors.md), [`write_heterodata()`](https://rprodigest.github.io/cityloom/reference/write_heterodata.md), [`read_npy()`](https://rprodigest.github.io/cityloom/reference/read_npy.md), [`loom_attach()`](https://rprodigest.github.io/cityloom/reference/loom_attach.md) |
| Interoperability | [`igraph::as.igraph()`](https://r.igraph.org/reference/as.igraph.html), [`loom_from_igraph()`](https://rprodigest.github.io/cityloom/reference/loom_from_igraph.md), [`tidygraph::as_tbl_graph()`](https://tidygraph.data-imaginist.com/reference/tbl_graph.html), [`as_nb()`](https://rprodigest.github.io/cityloom/reference/as_nb.md), [`loom_utm()`](https://rprodigest.github.io/cityloom/reference/loom_utm.md) |

## Compared with city2graph

[city2graph](https://city2graph.net) is a Python package for the same
job. ‘cityloom’ covers its graph builders and goes further in several
places:

|  | city2graph (Python) | cityloom (R) |
|----|----|----|
| Proximity graphs | kNN, Delaunay, Gabriel, RNG, EMST, fixed radius, Waxman | the same, plus the full beta-skeleton family and mutual kNN |
| Distance metrics | Euclidean, Manhattan, network | Euclidean, Manhattan, network, for every builder |
| Polygon contiguity | queen, rook | queen, rook, with shared boundary length and a minimum-contact filter |
| Street graphs | primal; dual | primal; angular dual with the deflection angle of every turn |
| Morphological graph | tessellation + streets | tessellation + streets, enclosed tessellation |
| Metapaths | by hops or weight | by hops (exact walk counts and mean cost) or by cost |
| Centrality | through NetworkX or rustworkx | built in, global or radius-limited (local) |
| Accessibility | isochrones | isochrones with several thresholds and nested bands, plus cumulative and gravity accessibility scores |
| GTFS | summary graph, trip OD pairs, export | summary graph, trip OD pairs, export, `frequencies.txt` expansion; base R only, no DuckDB |
| Graph ML | in-memory PyG `Data`/`HeteroData` | geometric features, spatially blocked splits, NumPy export that loads as `HeteroData`, predictions read back with [`read_npy()`](https://rprodigest.github.io/cityloom/reference/read_npy.md) |
| Spatial statistics | n/a | ‘spdep’ neighbour lists |
| Graph libraries | NetworkX, rustworkx | ‘igraph’, ‘tidygraph’ |
| Required dependencies | GeoPandas, NetworkX, rustworkx | ‘sf’, ‘igraph’, ‘Matrix’ |

Where city2graph is ahead: it downloads data itself (Overture Maps,
OpenStreetMap transit routes as a synthetic GTFS feed, GBFS shared
mobility), and it hands tensors straight to PyTorch in the same Python
session. In R, download data with packages such as ‘osmdata’ or
‘osmextract’; their `sf` output plugs straight into ‘cityloom’.

## Licence

GPL (\>= 3). See
[`LICENSE.md`](https://rprodigest.github.io/cityloom/LICENSE.md). The
`loomtown` example data are synthetic and released under the same
licence.
