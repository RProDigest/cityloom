# Write a GTFS feed

Writes the tables of a feed (as returned by \[read_gtfs()\], possibly
filtered or edited) as GTFS text files, into a folder or a \`.zip\`
file.

## Usage

``` r
write_gtfs(feed, path)
```

## Arguments

- feed:

  A named list of data frames, such as a \`loom_gtfs\`.

- path:

  Output folder, or a path ending in \`.zip\`. Writing a zip needs a zip
  program (see \[utils::zip()\]).

## Value

\`path\`, invisibly.

## Examples

``` r
feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                              package = "cityloom"))
out <- write_gtfs(feed, file.path(tempdir(), "loomtown_copy"))
list.files(out)
#> [1] "agency.txt"         "calendar.txt"       "calendar_dates.txt"
#> [4] "routes.txt"         "stop_times.txt"     "stops.txt"         
#> [7] "trips.txt"         
identical(read_gtfs(out)$stops, feed$stops)
#> [1] TRUE
```
