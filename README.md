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
| Transit | `read_gtfs()`, `graph_gtfs()` (travel time, trips, headway, routes per link, by day and time window) |
| Metapaths | `add_metapath()` (exact walk counts and mean costs), `add_metapath_by_cost()` |
| Machine learning | `loom_featurise()`, `loom_split()`, `loom_tensors()`, `write_heterodata()` |
| Interoperability | `igraph::as.igraph()`, `loom_from_igraph()`, `tidygraph::as_tbl_graph()`, `as_nb()`, `loom_utm()` |

## Compared with city2graph

[city2graph](https://city2graph.net) is a Python package for the same job.
'cityloom' covers its graph builders and adds:

* the beta-skeleton family between Gabriel and relative neighbourhood graphs;
* rook contiguity with shared boundary lengths and a minimum-contact filter;
* angular dual street graphs (deflection angle per turn);
* metapaths that report exact walk counts and the mean cost of the walks;
* geometric node features and spatially blocked train/validation/test splits;
* 'spdep' neighbour lists for spatial statistics, and 'tidygraph' output;
* PyTorch Geometric export through plain NumPy files, with no Python needed
  on the R side.

Data download helpers (Overture Maps, OpenStreetMap transit) are left to
existing R packages such as 'osmdata' and 'osmextract';
their `sf` output plugs straight into 'cityloom'.

## Licence

MIT. The `loomtown` example data are synthetic and released under the same
licence.
