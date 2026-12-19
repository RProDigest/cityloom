# cityloom 0.1.0

* First release.
* `loom` heterogeneous spatial graph class with `weave()`, `loom_subset()`,
  `loom_rename()`, accessors, `print()`, `summary()` and `plot()` methods.
* Proximity graphs: `graph_knn()`, `graph_delaunay()`, `graph_gabriel()`,
  `graph_rng()`, `graph_beta_skeleton()`, `graph_emst()`, `graph_radius()`,
  `graph_waxman()`, with Euclidean, Manhattan or street-network distances.
* Polygon graphs: `graph_contiguity()` (queen or rook, shared boundary
  length) and `graph_containment()`; cross-layer `bridge_layers()`.
* Urban form: `tessellate()`, `street_enclosures()`, `graph_morphology()`.
* Streets: `streets_to_graph()`, `graph_dual()` with deflection angles,
  `network_distance_matrix()`, `graph_filter_distance()`, `isochrone()`.
* Flows and transit: `graph_od()`, `read_gtfs()`, `graph_gtfs()` (with
  `frequencies.txt` expansion, headways and routes per link).
* Metapaths: `add_metapath()` and `add_metapath_by_cost()`.
* Machine learning: `loom_featurise()`, `loom_split()`, `loom_tensors()`,
  `write_heterodata()`.
* Conversions: `igraph::as.igraph()`, `loom_from_igraph()`,
  `tidygraph::as_tbl_graph()`, `as_nb()`; `loom_utm()` projection helper.
* Network analysis: `loom_centrality()` (degree, strength, betweenness,
  closeness, harmonic, eigenvector, PageRank; global or within a cost
  radius) and `loom_accessibility()` (cumulative, exponential, Gaussian or
  power decay; Euclidean, Manhattan or street-network costs).
* `isochrone()` takes several thresholds at once, fills holes and can
  return non-overlapping bands.
* Python round trip: `read_npy()` and `loom_attach()` bring predictions and
  embeddings saved from PyTorch back onto node layers.
* GTFS: `gtfs_od_pairs()` (trip-level stop-to-stop hops) and `write_gtfs()`.
* `loomtown` synthetic example data and GTFS feed.
