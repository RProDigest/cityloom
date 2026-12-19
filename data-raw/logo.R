# Draws the cityloom hex sticker: man/figures/logo.png
# Run from the package root: Rscript data-raw/logo.R
library(grid)
navy <- "#0B1F3A"; block <- "#16325C"; gold <- "#E69F00"; ink <- "#F8FAFC"
warp_col <- c("#56B4E9", "#009E73", "#E69F00", "#56B4E9", "#009E73")
weft_col <- c("#CC79A7", "#F0E442", "#D55E00", "#CC79A7")
w_px <- 1037; h_px <- 1200
ragg::agg_png("man/figures/logo.png", width = w_px, height = h_px, res = 600,
              background = "transparent")
# pointy-top regular hexagon filling the canvas (width / height = sqrt(3) / 2)
hex_xy <- function(r) {
  ang <- (90 + 60 * 0:5) * pi / 180
  list(x = 0.5 + r * cos(ang) / (sqrt(3) / 2), y = 0.5 + r * sin(ang))
}
outer <- hex_xy(0.5)
inner <- hex_xy(0.47)
grid.newpage()
grid.polygon(outer$x, outer$y, gp = gpar(fill = gold, col = NA))
grid.polygon(inner$x, inner$y, gp = gpar(fill = navy, col = NA))
pushViewport(viewport(clip = polygonGrob(inner$x, inner$y)))
# faint street blocks behind the weave
for (i in 0:6) for (j in 0:7) {
  grid.rect(x = 0.07 + i * 0.145, y = 0.06 + j * 0.115, width = 0.11,
            height = 0.085, gp = gpar(fill = block, col = NA))
}
xs <- seq(0.30, 0.70, length.out = 5)   # warp threads (vertical)
ys <- seq(0.50, 0.80, length.out = 4)   # weft threads (horizontal)
lw <- 4.2
for (k in seq_along(xs)) {
  grid.lines(x = xs[k], y = c(0.43, 0.87),
             gp = gpar(col = warp_col[k], lwd = lw, lineend = "round"))
}
for (m in seq_along(ys)) {
  grid.lines(x = c(0.22, 0.78), y = ys[m],
             gp = gpar(col = weft_col[m], lwd = lw, lineend = "round"))
  for (k in seq_along(xs)) if ((k + m) %% 2 == 0) {   # warp over weft
    grid.lines(x = xs[k], y = ys[m] + c(-0.022, 0.022),
               gp = gpar(col = navy, lwd = lw + 4, lineend = "butt"))
    grid.lines(x = xs[k], y = ys[m] + c(-0.026, 0.026),
               gp = gpar(col = warp_col[k], lwd = lw, lineend = "butt"))
  }
}
# a small graph riding on the fabric
nodes <- rbind(c(1, 1), c(3, 2), c(5, 1), c(2, 4), c(4, 3), c(5, 4))
pts <- cbind(xs[nodes[, 1]], ys[nodes[, 2]])
links <- rbind(c(1, 2), c(2, 3), c(2, 4), c(2, 5), c(5, 6), c(4, 5))
for (r in seq_len(nrow(links))) {
  grid.lines(x = pts[links[r, ], 1], y = pts[links[r, ], 2],
             gp = gpar(col = ink, lwd = 1.3))
}
grid.points(x = pts[, 1], y = pts[, 2], pch = 21, size = unit(2.4, "mm"),
            gp = gpar(fill = ink, col = navy, lwd = 1.4))
popViewport()
grid.text("cityloom", x = 0.5, y = 0.29,
          gp = gpar(col = ink, fontsize = 13.5, fontface = "bold",
                    fontfamily = "sans"))
grid.lines(x = c(0.36, 0.64), y = 0.215, gp = gpar(col = gold, lwd = 1.2))
invisible(dev.off())
