# Read a NumPy .npy file

A small reader for \`.npy\` files (format versions 1 to 3) holding
booleans, integers or floats, such as model predictions or embeddings
saved from Python with \`numpy.save()\`. Together with
\[write_heterodata()\] it closes the loop between R and PyTorch
Geometric.

## Usage

``` r
read_npy(path)
```

## Arguments

- path:

  Path to a \`.npy\` file.

## Value

A numeric (or logical) vector for 1-d arrays, a matrix for 2-d arrays,
or an array.

## Examples

``` r
f <- tempfile(fileext = ".npy")
cityloom:::.write_npy(matrix(1:6 / 2, 3), f)
read_npy(f)
#>      [,1] [,2]
#> [1,]  0.5  2.0
#> [2,]  1.0  2.5
#> [3,]  1.5  3.0
```
