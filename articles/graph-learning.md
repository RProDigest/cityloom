# Urban graphs for machine learning

Graph neural networks need typed nodes with features, typed edges, and
an honest way to hold data out. ‘cityloom’ covers each step in R and
writes the result in a form PyTorch Geometric reads directly.

``` r

library(cityloom)
```

## 1. Build a heterogeneous graph

``` r

g <- graph_morphology(loomtown$buildings, loomtown$streets)
g <- weave(g, poi = loomtown$pois)
g <- bridge_layers(g, k = 1, source_types = "poi", target_types = "movement")
loom_relations(g)
#>                     relation   source      name   target n_edges
#> 1        place|touches|place    place   touches    place     392
#> 2 movement|connects|movement movement  connects movement     236
#> 3       place|faces|movement    place     faces movement     413
#> 4     poi|is_nearby|movement      poi is_nearby movement      40
```

## 2. Compose metapaths

A metapath turns a chain of relations into a direct relation. Here, two
points of interest are linked when they sit on the same or adjacent
street segments. Each new edge records how many walks connect the pair
and the mean length of those walks.

``` r

g <- add_metapath(
  g,
  list(c("poi", "is_nearby", "movement"),
       c("movement", "connects", "movement"),
       c("movement", "is_nearby", "poi")),
  name = "street_link", edge_attr = "weight"
)
head(sf::st_drop_geometry(loom_edges(g, "street_link")))
#>   from to n_paths   weight
#> 1    9  1       1 184.9837
#> 2   29  1       1 196.6803
#> 3   32  1       1 177.3390
#> 4   35  1       1 185.6752
#> 5    3  2       1 224.8273
#> 6   17  5       1 173.8564
```

Relations defined by cost, such as “reachable within 300 m”, come from
[`add_metapath_by_cost()`](https://rprodigest.github.io/cityloom/reference/add_metapath_by_cost.md).

## 3. Add node features

``` r

g <- loom_featurise(g)
names(sf::st_drop_geometry(loom_nodes(g, "place")))
#>  [1] "building_id"  "use"          "levels"       "enclosure_id" "node_id"     
#>  [6] "area"         "perimeter"    "compactness"  "elongation"   "orientation" 
#> [11] "deg_touches"  "deg_faces"
```

## 4. Split by space, not at random

Neighbouring cells are alike, so a random split leaks information
between training and test data.
[`loom_split()`](https://rprodigest.github.io/cityloom/reference/loom_split.md)
assigns whole spatial blocks instead.

``` r

set.seed(1)
g <- loom_split(g, type = "place", prop = c(0.7, 0.15, 0.15))
table(loom_nodes(g, "place")$split)
#> 
#>  test train   val 
#>    33   133    31
```

## 5. Export

[`loom_tensors()`](https://rprodigest.github.io/cityloom/reference/loom_tensors.md)
gives feature matrices and zero-based edge indices in PyTorch Geometric
layout.
[`write_heterodata()`](https://rprodigest.github.io/cityloom/reference/write_heterodata.md)
writes them as NumPy files with a small loader script.

``` r

tt <- loom_tensors(g)
tt
#> <loom_tensors> PyTorch Geometric layout
#>   x[place]: 197 x 10
#>   x[movement]: 90 x 8
#>   x[poi]: 40 x 4
#>   edge_index[place|touches|place]: 2 x 392
#>   edge_index[movement|connects|movement]: 2 x 236
#>   edge_index[place|faces|movement]: 2 x 413
#>   edge_index[poi|is_nearby|movement]: 2 x 40
#>   edge_index[poi|street_link|poi]: 2 x 50
out <- write_heterodata(tt, file.path(tempdir(), "loomtown_pyg"))
list.files(out)
#>  [1] "edge_attr_movement__connects__movement.npy" 
#>  [2] "edge_attr_place__faces__movement.npy"       
#>  [3] "edge_attr_place__touches__place.npy"        
#>  [4] "edge_attr_poi__is_nearby__movement.npy"     
#>  [5] "edge_attr_poi__street_link__poi.npy"        
#>  [6] "edge_index_movement__connects__movement.npy"
#>  [7] "edge_index_place__faces__movement.npy"      
#>  [8] "edge_index_place__touches__place.npy"       
#>  [9] "edge_index_poi__is_nearby__movement.npy"    
#> [10] "edge_index_poi__street_link__poi.npy"       
#> [11] "load_heterodata.py"                         
#> [12] "metadata.json"                              
#> [13] "split_place.npy"                            
#> [14] "x_movement.npy"                             
#> [15] "x_place.npy"                                
#> [16] "x_poi.npy"
```

In Python:

``` python
from load_heterodata import load_heterodata
data = load_heterodata("loomtown_pyg")   # a torch_geometric HeteroData
```

## How this compares with city2graph

‘cityloom’ covers the graph builders of the Python package ‘city2graph’
(proximity, contiguity, morphology, OD flows, GTFS travel summaries,
metapaths, conversions) and adds the beta-skeleton family, rook
contiguity with shared boundary lengths, angular dual graphs, metapath
walk counts and mean costs, geometric features, spatially blocked splits
and ‘spdep’ neighbour lists, without needing Python on the R side.
