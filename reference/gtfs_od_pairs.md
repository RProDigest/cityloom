# Trip-level origin-destination pairs from GTFS

Lists every scheduled hop between consecutive stops: one row per trip
and stop pair, with departure and arrival times, in-vehicle time and the
route. Frequency-based trips are expanded. This is the disaggregated
table behind \[graph_gtfs()\], useful for timetable analysis,
time-expanded graphs or custom aggregations.

## Usage

``` r
gtfs_od_pairs(
  feed,
  date = NULL,
  start = "00:00:00",
  end = "48:00:00",
  crs = NULL,
  geometry = TRUE
)
```

## Arguments

- feed:

  A feed from \[read_gtfs()\], or a path to one.

- date:

  Optional date (\`Date\` or \`"YYYY-MM-DD"\`). Only services running
  that day are used. If \`NULL\`, all trips are used.

- start, end:

  Time window as \`"HH:MM:SS"\`; a link counts when its departure falls
  inside it. Times past midnight (\`"25:10:00"\`) work.

- crs:

  Optional CRS to transform the stops to (for example a UTM EPSG code).
  Defaults to WGS 84.

- geometry:

  Return an \`sf\` table with a straight line per hop.

## Value

A data frame (or \`sf\`) with \`from\`, \`to\`, \`trip_id\`,
\`route_id\`, \`departure\`, \`arrival\` (\`"HH:MM:SS"\`),
\`departure_s\` (seconds after midnight) and \`travel_time\` (seconds).

## Examples

``` r
feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                              package = "cityloom"))
od <- gtfs_od_pairs(feed, date = "2026-03-02", start = "07:00:00",
                    end = "08:00:00", geometry = FALSE)
head(od)
#>   from to trip_id route_id departure  arrival departure_s travel_time
#> 1   S1 S2  AWK013        A  07:00:00 07:02:00       25200         120
#> 2   S5 S4  AWK014        A  07:00:00 07:02:00       25200         120
#> 3   S6 S7  BWK057        B  07:00:00 07:02:30       25200         150
#> 4   S9 S8  BWK058        B  07:00:00 07:02:30       25200         150
#> 5   S2 S3  AWK013        A  07:02:00 07:04:00       25320         120
#> 6   S4 S3  AWK014        A  07:02:00 07:04:00       25320         120
```
