# Write a loom as files that load into PyTorch Geometric

Writes one NumPy \`.npy\` file per feature matrix, edge index and edge
attribute matrix, a \`metadata.json\` describing them, and a short
Python script, \`load_heterodata.py\`, that rebuilds a
\`torch_geometric.data. HeteroData\` object. No Python is needed on the
R side.

## Usage

``` r
write_heterodata(x, dir, ...)
```

## Arguments

- x:

  A \`loom\` or the output of \[loom_tensors()\].

- dir:

  Output folder (created if needed).

- ...:

  Passed to \[loom_tensors()\] when \`x\` is a \`loom\`.

## Value

The folder path, invisibly.

## Examples

``` r
g <- loom_featurise(graph_contiguity(loomtown$zones, type = "zone"))
out <- write_heterodata(g, file.path(tempdir(), "zones_pyg"))
list.files(out)
#> [1] "edge_attr_zone__touches__zone.npy"  "edge_index_zone__touches__zone.npy"
#> [3] "load_heterodata.py"                 "metadata.json"                     
#> [5] "x_zone.npy"                        
```
