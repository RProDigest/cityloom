# Stop-to-stop travel summary graph from GTFS

Summarises scheduled services between consecutive stops into a weighted
graph: mean in-vehicle travel time, number of trips, mean headway and
the routes that serve each link. Frequency-based trips in
\`frequencies.txt\` are expanded into one departure per headway.
Services can be limited to one day and a time window, which gives peak
or off-peak networks.

## Usage

``` r
graph_gtfs(feed, date = NULL, start = "00:00:00", end = "48:00:00", crs = NULL)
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

## Value

A directed \`loom\` with node type \`"stop"\` and relation
\`"stop\|ride\|stop"\`. Edges carry \`travel_time\` (seconds, the
\`weight\`), \`n_trips\`, \`headway\` (seconds), \`trips_per_hour\` and
\`routes\`. Nodes carry \`departures\`.

## Examples

``` r
feed <- read_gtfs(system.file("extdata", "loomtown_gtfs.zip",
                              package = "cityloom"))
am <- graph_gtfs(feed, date = "2026-03-02", start = "07:00:00",
                 end = "09:00:00", crs = 32735)
loom_edges(am)[, c("from", "to", "travel_time", "n_trips", "headway")]
#> Simple feature collection with 16 features and 5 fields
#> Geometry type: LINESTRING
#> Dimension:     XY
#> Bounding box:  xmin: 600050 ymin: 7100050 xmax: 600580 ymax: 7100450
#> Projected CRS: WGS 84 / UTM zone 35S
#> First 10 features:
#>    from to travel_time n_trips headway                       geometry
#> 1    S1 S2         120      12     600 LINESTRING (600060 7100050,...
#> 2    S2 S1         120      12     600 LINESTRING (600180 7100150,...
#> 3    S2 S3         120      12     600 LINESTRING (600180 7100150,...
#> 4    S3 S2         120      12     600 LINESTRING (600300 7100250,...
#> 5    S3 S4         120      12     600 LINESTRING (600300 7100250,...
#> 6    S3 S7         150       6    1200 LINESTRING (600300 7100250,...
#> 7    S3 S8         150       6    1200 LINESTRING (600300 7100250,...
#> 8    S4 S3         120      12     600 LINESTRING (600420 7100350,...
#> 9    S4 S5         120      12     600 LINESTRING (600420 7100350,...
#> 10   S5 S4         120      12     600 LINESTRING (600540 7100450,...
```
