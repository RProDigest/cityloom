# Convert a loom to a tidygraph

Convert a loom to a tidygraph

## Usage

``` r
# S3 method for class 'loom'
as_tbl_graph(x, ...)
```

## Arguments

- x:

  A \`loom\`.

- ...:

  Passed to \[as.igraph.loom()\].

## Value

A \`tbl_graph\`.

## Examples

``` r
if (requireNamespace("tidygraph", quietly = TRUE)) {
  tidygraph::as_tbl_graph(graph_knn(loomtown$pois, k = 3))
}
#> # A tbl_graph: 40 nodes and 78 edges
#> #
#> # An undirected simple graph with 1 component
#> #
#> # Node Data: 40 × 8 (active)
#>    name    node_type node_id       x        y wkt                poi_id category
#>    <chr>   <chr>     <chr>     <dbl>    <dbl> <chr>              <chr>  <chr>   
#>  1 node:1  node      1       600094. 7100464. POINT (600093.705… p01    clinic  
#>  2 node:2  node      2       600449. 7100250. POINT (600448.885… p02    cafe    
#>  3 node:3  node      3       600466. 7100144. POINT (600466.460… p03    shop    
#>  4 node:4  node      4       600458. 7100297. POINT (600457.619… p04    shop    
#>  5 node:5  node      5       600282. 7100384. POINT (600281.563… p05    cafe    
#>  6 node:6  node      6       600299. 7100239. POINT (600298.818… p06    cafe    
#>  7 node:7  node      7       600009. 7100390. POINT (600008.739… p07    shop    
#>  8 node:8  node      8       600325. 7100334. POINT (600324.510… p08    clinic  
#>  9 node:9  node      9       600194. 7100452. POINT (600193.797… p09    shop    
#> 10 node:10 node      10      600491. 7100292. POINT (600491.408… p10    cafe    
#> # ℹ 30 more rows
#> #
#> # Edge Data: 78 × 6
#>    from    to relation      wkt                                     weight  rank
#>   <int> <int> <chr>         <chr>                                    <dbl> <int>
#> 1     1    29 node|knn|node LINESTRING (600093.705674137 7100463.8…   61.4     1
#> 2     2    19 node|knn|node LINESTRING (600448.88565694 7100249.93…   22.0     1
#> 3     2     3 node|knn|node LINESTRING (600448.88565694 7100249.93…  108.      1
#> # ℹ 75 more rows
```
