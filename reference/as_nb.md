# Convert a relation to an spdep neighbour list

Turns one same-type relation into an object of class \`nb\`, the
neighbour list format of 'spdep' and 'sfdep', so the graph can feed
spatial autocorrelation tests and spatial regression. No extra package
is needed to build it.

## Usage

``` r
as_nb(x, relation = NULL, symmetric = TRUE)
```

## Arguments

- x:

  A \`loom\`.

- relation:

  Relation key or unique name. Must link a type to itself.

- symmetric:

  Make the neighbour list symmetric.

## Value

An \`nb\` object in node order.

## Examples

``` r
nb <- as_nb(graph_contiguity(loomtown$zones), "touches")
summary(lengths(nb))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   3.000   3.000   3.000   3.667   4.500   5.000 
```
