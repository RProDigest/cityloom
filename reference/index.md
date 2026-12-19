# Package index

## The loom object

A heterogeneous spatial graph and its accessors.

- [`loom()`](https://rprodigest.github.io/cityloom/reference/loom.md) :
  Create a heterogeneous spatial graph
- [`is_loom()`](https://rprodigest.github.io/cityloom/reference/is_loom.md)
  : Test whether an object is a loom
- [`loom_nodes()`](https://rprodigest.github.io/cityloom/reference/loom_access.md)
  [`loom_edges()`](https://rprodigest.github.io/cityloom/reference/loom_access.md)
  [`loom_types()`](https://rprodigest.github.io/cityloom/reference/loom_access.md)
  [`loom_relations()`](https://rprodigest.github.io/cityloom/reference/loom_access.md)
  : Access node layers and relations of a loom
- [`weave()`](https://rprodigest.github.io/cityloom/reference/weave.md)
  : Weave graphs and layers into one heterogeneous graph
- [`loom_subset()`](https://rprodigest.github.io/cityloom/reference/loom_subset.md)
  : Subset a loom by node ids
- [`loom_rename()`](https://rprodigest.github.io/cityloom/reference/loom_rename.md)
  : Rename node types or relations
- [`clip_loom()`](https://rprodigest.github.io/cityloom/reference/clip_loom.md)
  : Clip a loom to an area
- [`largest_component()`](https://rprodigest.github.io/cityloom/reference/largest_component.md)
  : Keep the largest connected component
- [`plot(`*`<loom>`*`)`](https://rprodigest.github.io/cityloom/reference/plot.loom.md)
  : Plot a loom

## Proximity graphs

- [`graph_knn()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_delaunay()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_beta_skeleton()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_gabriel()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_rng()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_emst()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_radius()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  [`graph_waxman()`](https://rprodigest.github.io/cityloom/reference/proximity.md)
  : Proximity graphs

## Polygons and layers

- [`graph_contiguity()`](https://rprodigest.github.io/cityloom/reference/graph_contiguity.md)
  : Polygon contiguity graph
- [`graph_containment()`](https://rprodigest.github.io/cityloom/reference/graph_containment.md)
  : Containment graph between zones and features
- [`bridge_layers()`](https://rprodigest.github.io/cityloom/reference/bridge_layers.md)
  : Bridge node layers with proximity edges

## Urban form

- [`tessellate()`](https://rprodigest.github.io/cityloom/reference/tessellate.md)
  : Morphological tessellation
- [`street_enclosures()`](https://rprodigest.github.io/cityloom/reference/street_enclosures.md)
  : Street enclosures
- [`graph_morphology()`](https://rprodigest.github.io/cityloom/reference/graph_morphology.md)
  : Morphological graph of places and movement

## Streets and isochrones

- [`streets_to_graph()`](https://rprodigest.github.io/cityloom/reference/streets_to_graph.md)
  : Turn street segments into a primal graph
- [`graph_dual()`](https://rprodigest.github.io/cityloom/reference/graph_dual.md)
  : Build the dual (line) graph of a street network
- [`network_distance_matrix()`](https://rprodigest.github.io/cityloom/reference/network_distance_matrix.md)
  : Network distances between two sets of locations
- [`graph_filter_distance()`](https://rprodigest.github.io/cityloom/reference/graph_filter_distance.md)
  : Keep the part of a graph within a cost of a centre
- [`isochrone()`](https://rprodigest.github.io/cityloom/reference/isochrone.md)
  : Isochrones: the areas reachable within one or more costs

## Network analysis

- [`loom_centrality()`](https://rprodigest.github.io/cityloom/reference/loom_centrality.md)
  : Node centrality, global or within a radius
- [`loom_accessibility()`](https://rprodigest.github.io/cityloom/reference/loom_accessibility.md)
  : Accessibility to opportunities

## Flows and transit

- [`graph_od()`](https://rprodigest.github.io/cityloom/reference/graph_od.md)
  : Origin-destination flow graph
- [`read_gtfs()`](https://rprodigest.github.io/cityloom/reference/read_gtfs.md)
  : Read a GTFS feed
- [`write_gtfs()`](https://rprodigest.github.io/cityloom/reference/write_gtfs.md)
  : Write a GTFS feed
- [`graph_gtfs()`](https://rprodigest.github.io/cityloom/reference/graph_gtfs.md)
  : Stop-to-stop travel summary graph from GTFS
- [`gtfs_od_pairs()`](https://rprodigest.github.io/cityloom/reference/gtfs_od_pairs.md)
  : Trip-level origin-destination pairs from GTFS

## Metapaths

- [`add_metapath()`](https://rprodigest.github.io/cityloom/reference/add_metapath.md)
  : Add metapath edges
- [`add_metapath_by_cost()`](https://rprodigest.github.io/cityloom/reference/add_metapath_by_cost.md)
  : Add edges between nodes reachable within a cost band

## Graph machine learning

- [`loom_featurise()`](https://rprodigest.github.io/cityloom/reference/loom_featurise.md)
  : Add geometric node features
- [`loom_split()`](https://rprodigest.github.io/cityloom/reference/loom_split.md)
  : Spatially blocked train, validation and test split
- [`loom_tensors()`](https://rprodigest.github.io/cityloom/reference/loom_tensors.md)
  : Tensor-ready arrays in PyTorch Geometric layout
- [`write_heterodata()`](https://rprodigest.github.io/cityloom/reference/write_heterodata.md)
  : Write a loom as files that load into PyTorch Geometric
- [`read_npy()`](https://rprodigest.github.io/cityloom/reference/read_npy.md)
  : Read a NumPy .npy file
- [`loom_attach()`](https://rprodigest.github.io/cityloom/reference/loom_attach.md)
  : Attach values to the nodes of one type

## Interoperability

- [`as.igraph(`*`<loom>`*`)`](https://rprodigest.github.io/cityloom/reference/as.igraph.loom.md)
  : Convert a loom to igraph
- [`loom_from_igraph()`](https://rprodigest.github.io/cityloom/reference/loom_from_igraph.md)
  : Rebuild a loom from igraph
- [`as_tbl_graph(`*`<loom>`*`)`](https://rprodigest.github.io/cityloom/reference/as_tbl_graph.loom.md)
  : Convert a loom to a tidygraph
- [`as_nb()`](https://rprodigest.github.io/cityloom/reference/as_nb.md)
  : Convert a relation to an spdep neighbour list
- [`loom_utm()`](https://rprodigest.github.io/cityloom/reference/loom_utm.md)
  : Project longitude/latitude data to its local UTM zone

## Data

- [`loomtown`](https://rprodigest.github.io/cityloom/reference/loomtown.md)
  : Loomtown: a small synthetic town

## Package

- [`cityloom`](https://rprodigest.github.io/cityloom/reference/cityloom-package.md)
  [`cityloom-package`](https://rprodigest.github.io/cityloom/reference/cityloom-package.md)
  : cityloom: weave urban data into heterogeneous spatial graphs
