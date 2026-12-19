# cityloom: weave urban data into heterogeneous spatial graphs

'cityloom' turns buildings, streets, zones, points of interest, transit
feeds and flows into typed graphs for network analysis and graph machine
learning. Every builder returns a \[loom()\]: an object that keeps each
node layer as \`sf\` and each relation as an edge table, so layers can
be woven together with \[weave()\], linked with \[bridge_layers()\] and
composed with \[add_metapath()\].

## Details

Main families: \* Proximity: \[graph_knn()\], \[graph_delaunay()\],
\[graph_gabriel()\], \[graph_rng()\], \[graph_beta_skeleton()\],
\[graph_emst()\], \[graph_radius()\], \[graph_waxman()\]. \* Polygons:
\[graph_contiguity()\], \[graph_containment()\]. \* Urban form:
\[tessellate()\], \[street_enclosures()\], \[graph_morphology()\]. \*
Streets: \[streets_to_graph()\], \[graph_dual()\],
\[network_distance_matrix()\], \[graph_filter_distance()\],
\[isochrone()\]. \* Flows and transit: \[graph_od()\], \[read_gtfs()\],
\[graph_gtfs()\]. \* Heterogeneous graphs: \[bridge_layers()\],
\[add_metapath()\], \[add_metapath_by_cost()\]. \* Machine learning:
\[loom_featurise()\], \[loom_split()\], \[loom_tensors()\],
\[write_heterodata()\]. \* Interoperability: \[as.igraph.loom()\],
\[loom_from_igraph()\], \[as_tbl_graph.loom()\], \[as_nb()\].

## See also

Useful links:

- <https://rprodigest.github.io/cityloom/>

- <https://github.com/RProDigest/cityloom>

- Report bugs at <https://github.com/RProDigest/cityloom/issues>

## Author

**Maintainer**: Mubanga Nsofu <RProDigest@protonmail.com> \[copyright
holder\]
