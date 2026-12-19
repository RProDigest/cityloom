# Changelog

## cityloom 0.1.0

- First release.
- `loom` heterogeneous spatial graph class with
  [`weave()`](https://rprodigest.github.io/cityloom/reference/weave.md),
  [`loom_subset()`](https://rprodigest.github.io/cityloom/reference/loom_subset.md),
  [`loom_rename()`](https://rprodigest.github.io/cityloom/reference/loom_rename.md),
  accessors, [`print()`](https://rdrr.io/r/base/print.html),
  [`summary()`](https://rdrr.io/r/base/summary.html) and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods.
- Proximity graphs:
  [`graph_knn()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_delaunay()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_gabriel()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_rng()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_beta_skeleton()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_emst()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_radius()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  [`graph_waxman()`](https://rprodigest.github.io/cityloom/reference/proximity.md),
  with Euclidean, Manhattan or street-network distances.
- Polygon graphs:
  [`graph_contiguity()`](https://rprodigest.github.io/cityloom/reference/graph_contiguity.md)
  (queen or rook, shared boundary length) and
  [`graph_containment()`](https://rprodigest.github.io/cityloom/reference/graph_containment.md);
  cross-layer
  [`bridge_layers()`](https://rprodigest.github.io/cityloom/reference/bridge_layers.md).
- Urban form:
  [`tessellate()`](https://rprodigest.github.io/cityloom/reference/tessellate.md),
  [`street_enclosures()`](https://rprodigest.github.io/cityloom/reference/street_enclosures.md),
  [`graph_morphology()`](https://rprodigest.github.io/cityloom/reference/graph_morphology.md).
- Streets:
  [`streets_to_graph()`](https://rprodigest.github.io/cityloom/reference/streets_to_graph.md),
  [`graph_dual()`](https://rprodigest.github.io/cityloom/reference/graph_dual.md)
  with deflection angles,
  [`network_distance_matrix()`](https://rprodigest.github.io/cityloom/reference/network_distance_matrix.md),
  [`graph_filter_distance()`](https://rprodigest.github.io/cityloom/reference/graph_filter_distance.md),
  [`isochrone()`](https://rprodigest.github.io/cityloom/reference/isochrone.md).
- Flows and transit:
  [`graph_od()`](https://rprodigest.github.io/cityloom/reference/graph_od.md),
  [`read_gtfs()`](https://rprodigest.github.io/cityloom/reference/read_gtfs.md),
  [`graph_gtfs()`](https://rprodigest.github.io/cityloom/reference/graph_gtfs.md)
  (with `frequencies.txt` expansion, headways and routes per link).
- Metapaths:
  [`add_metapath()`](https://rprodigest.github.io/cityloom/reference/add_metapath.md)
  and
  [`add_metapath_by_cost()`](https://rprodigest.github.io/cityloom/reference/add_metapath_by_cost.md).
- Machine learning:
  [`loom_featurise()`](https://rprodigest.github.io/cityloom/reference/loom_featurise.md),
  [`loom_split()`](https://rprodigest.github.io/cityloom/reference/loom_split.md),
  [`loom_tensors()`](https://rprodigest.github.io/cityloom/reference/loom_tensors.md),
  [`write_heterodata()`](https://rprodigest.github.io/cityloom/reference/write_heterodata.md).
- Conversions:
  [`igraph::as.igraph()`](https://r.igraph.org/reference/as.igraph.html),
  [`loom_from_igraph()`](https://rprodigest.github.io/cityloom/reference/loom_from_igraph.md),
  [`tidygraph::as_tbl_graph()`](https://tidygraph.data-imaginist.com/reference/tbl_graph.html),
  [`as_nb()`](https://rprodigest.github.io/cityloom/reference/as_nb.md);
  [`loom_utm()`](https://rprodigest.github.io/cityloom/reference/loom_utm.md)
  projection helper.
- Network analysis:
  [`loom_centrality()`](https://rprodigest.github.io/cityloom/reference/loom_centrality.md)
  (degree, strength, betweenness, closeness, harmonic, eigenvector,
  PageRank; global or within a cost radius) and
  [`loom_accessibility()`](https://rprodigest.github.io/cityloom/reference/loom_accessibility.md)
  (cumulative, exponential, Gaussian or power decay; Euclidean,
  Manhattan or street-network costs).
- [`isochrone()`](https://rprodigest.github.io/cityloom/reference/isochrone.md)
  takes several thresholds at once, fills holes and can return
  non-overlapping bands.
- Python round trip:
  [`read_npy()`](https://rprodigest.github.io/cityloom/reference/read_npy.md)
  and
  [`loom_attach()`](https://rprodigest.github.io/cityloom/reference/loom_attach.md)
  bring predictions and embeddings saved from PyTorch back onto node
  layers.
- GTFS:
  [`gtfs_od_pairs()`](https://rprodigest.github.io/cityloom/reference/gtfs_od_pairs.md)
  (trip-level stop-to-stop hops) and
  [`write_gtfs()`](https://rprodigest.github.io/cityloom/reference/write_gtfs.md).
- `loomtown` synthetic example data and GTFS feed.
