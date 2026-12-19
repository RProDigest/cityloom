rand_pts <- function(n = 30, seed = 1) {
  set.seed(seed)
  sf::st_as_sf(data.frame(x = runif(n, 0, 1000), y = runif(n, 0, 1000)),
               coords = c("x", "y"), crs = 32735)
}
pair_keys <- function(e) paste(pmin(as.integer(e$from), as.integer(e$to)),
                               pmax(as.integer(e$from), as.integer(e$to)))
