# cityloom <img src="man/figures/logo.png" align="right" height="139" alt="cityloom hex logo" />

**Weave urban data into heterogeneous spatial graphs.**

'cityloom' turns buildings, streets, zones, points of interest, transit
feeds and origin-destination flows into typed graphs for network analysis
and graph machine learning. Every builder returns a `loom`: node layers stay
as `sf` data frames and each relation is an edge table, so you can weave
layers together, compose metapaths and export to 'igraph', 'tidygraph',
'spdep' or PyTorch Geometric.

## Installation

```r
# from CRAN, once released
# install.packages("cityloom")

# development version from GitHub
# remotes::install_github("RProDigest/cityloom")
```

## A first graph

```r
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
|---|---|
| Graph object | `loom()`, `weave()`, `loom_nodes()`, `loom_edges()`, `loom_relations()`, `loom_subset()`, `loom_rename()`, `plot()` |
| Proximity | `graph_knn()`, `graph_delaunay()`, `graph_gabriel()`, `graph_rng()`, `graph_beta_skeleton()`, `graph_emst()`, `graph_radius()`, `graph_waxman()` (Euclidean, Manhattan or street-network distance) |
| Polygons | `graph_contiguity()` (queen/rook, shared boundary length), `graph_containment()` |
| Layers | `bridge_layers()` (kNN or radius between every pair of node types) |
| Urban form | `tessellate()`, `street_enclosures()`, `graph_morphology()` |
| Streets | `streets_to_graph()`, `graph_dual()` (deflection angles), `network_distance_matrix()`, `graph_filter_distance()`, `isochrone()` |
| Flows | `graph_od()` (edge list or matrix, thresholds, net flows) |
| Transit | `read_gtfs()`, `graph_gtfs()` (travel time, trips, headway, routes per link, by day and time window), `gtfs_od_pairs()`, `write_gtfs()` |
| Network analysis | `loom_centrality()` (degree, strength, betweenness, closeness, harmonic, eigenvector, PageRank; global or within a radius), `loom_accessibility()` (cumulative or gravity decay) |
| Metapaths | `add_metapath()` (exact walk counts and mean costs), `add_metapath_by_cost()` |
| Machine learning | `loom_featurise()`, `loom_split()`, `loom_tensors()`, `write_heterodata()`, `read_npy()`, `loom_attach()` |
| Interoperability | `igraph::as.igraph()`, `loom_from_igraph()`, `tidygraph::as_tbl_graph()`, `as_nb()`, `loom_utm()` |

## Compared with city2graph

[city2graph](https://city2graph.net) is a Python package for the same job.
'cityloom' covers its graph builders and goes further in several places:

| | city2graph (Python) | cityloom (R) |
|---|---|---|
| Proximity graphs | kNN, Delaunay, Gabriel, RNG, EMST, fixed radius, Waxman | the same, plus the full beta-skeleton family and mutual kNN |
| Distance metrics | Euclidean, Manhattan, network | Euclidean, Manhattan, network, for every builder |
| Polygon contiguity | queen, rook | queen, rook, with shared boundary length and a minimum-contact filter |
| Street graphs | primal; dual | primal; angular dual with the deflection angle of every turn |
| Morphological graph | tessellation + streets | tessellation + streets, enclosed tessellation |
| Metapaths | by hops or weight | by hops (exact walk counts and mean cost) or by cost |
| Centrality | through NetworkX or rustworkx | built in, global or radius-limited (local) |
| Accessibility | isochrones | isochrones with several thresholds and nested bands, plus cumulative and gravity accessibility scores |
| GTFS | summary graph, trip OD pairs, export | summary graph, trip OD pairs, export, `frequencies.txt` expansion; base R only, no DuckDB |
| Graph ML | in-memory PyG `Data`/`HeteroData` | geometric features, spatially blocked splits, NumPy export that loads as `HeteroData`, predictions read back with `read_npy()` |
| Spatial statistics | n/a | 'spdep' neighbour lists |
| Graph libraries | NetworkX, rustworkx | 'igraph', 'tidygraph' |
| Required dependencies | GeoPandas, NetworkX, rustworkx | 'sf', 'igraph', 'Matrix' |

Where city2graph is ahead: it downloads data itself (Overture Maps,
OpenStreetMap transit routes as a synthetic GTFS feed, GBFS shared mobility),
and it hands tensors straight to PyTorch in the same Python session. In R,
download data with packages such as 'osmdata' or 'osmextract';
their `sf` output plugs straight into 'cityloom'.

## Licence

GPL (>= 3). See [`LICENSE.md`](LICENSE.md). The `loomtown` example data are
synthetic and released under the same licence.
