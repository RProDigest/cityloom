# Read a GTFS feed

Reads the text files of a GTFS feed (a zip file or a folder) into a list
of data frames, all columns as character. Only base R is used, so no
database or extra package is needed.

## Usage

``` r
read_gtfs(
  path,
  files = c("agency", "stops", "routes", "trips", "stop_times", "calendar",
    "calendar_dates", "frequencies")
)
```

## Arguments

- path:

  Path to a GTFS \`.zip\` file or an unzipped folder.

- files:

  Which files to read (without \`.txt\`). Missing optional files are
  skipped.

## Value

A list of class \`loom_gtfs\`.

## Examples

``` r
feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                              package = "cityloom"))
names(feed)
#> [1] "agency"         "stops"          "routes"         "trips"         
#> [5] "stop_times"     "calendar"       "calendar_dates"
```
