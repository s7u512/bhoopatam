# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Drawing a poster small, and looking at its colours

# A matrix of colours, one per pixel, with the top row first
look <- function(poster, dpi = 60) {
  before <- grDevices::dev.cur()
  capture <- ragg::agg_capture(poster$width, poster$height, units = "cm", res = dpi)
  device <- grDevices::dev.cur()
  on.exit({
    grDevices::dev.off(device)
    if (before > 1) grDevices::dev.set(before)
  })
  suppressMessages(draw_poster(poster))
  capture(native = FALSE)
}

# The colour at a place on the ground, in metres from the centre
colour_at <- function(picture, poster, x, y) {
  half <- half_page(poster)
  column <- ceiling((x + half[1]) / (2 * half[1]) * ncol(picture))
  row <- ceiling((half[2] - y) / (2 * half[2]) * nrow(picture))
  # Some colours come back by name, such as "orangered4"
  grDevices::rgb(t(grDevices::col2rgb(picture[row, column])), maxColorValue = 255)
}

# A made-up place, 1 km from the centre to the edge, facing the sea to the west. A river 200 m wide
# runs into it along y = 0, and a road crosses the river at x = 500.
tiny_place <- function(layers = c("roads", "sea", "water")) {
  square <- place_square(0, 0, 1000)
  box <- function(x1, x2, y1, y2) {
    corners <- cbind(c(x1, x2, x2, x1, x1), c(y1, y1, y2, y2, y1))
    sf::st_sfc(sf::st_polygon(list(corners)), crs = sf::st_crs(square))
  }
  road <- sf::st_sfc(sf::st_linestring(cbind(500, c(-1000, 1000))), crs = sf::st_crs(square))
  shapes <- list(
    roads = sf::st_sf(class = "motorway", geometry = road),
    sea = box(-1000, -500, -1000, 1000),
    water = box(-500, 1000, -100, 100)
  )
  place <- list(
    name = "Tiny", country = "India", local_names = NULL, address = "Tiny, India", lat = 0, lon = 0
  )
  chosen <- shapes[layers]
  names(chosen) <- sub("^roads$", "roads_driving", layers)
  new_place(c(place, distance = 1000), chosen)
}

draw_on_nothing <- function(poster) {
  before <- grDevices::dev.cur()
  ragg::agg_capture(poster$width, poster$height, units = "cm", res = 20)
  device <- grDevices::dev.cur()
  on.exit({
    grDevices::dev.off(device)
    if (before > 1) grDevices::dev.set(before)
  })
  draw_poster(poster)
}

# Prints a poster in a window, and returns the colours in it. If the window is `resized`, the plot is
# replayed at the new size, as RStudio does.
preview <- function(poster, size, resized = NULL) {
  window <- function(size, draw) {
    capture <- ragg::agg_capture(size[1], size[2], units = "px", background = "transparent")
    device <- grDevices::dev.cur()
    on.exit(grDevices::dev.off(device))
    grDevices::dev.control("enable")
    recorded <- draw()
    list(colours = capture(native = FALSE), recorded = recorded)
  }
  first <- window(size, function() {
    suppressMessages(print(poster))
    grDevices::recordPlot()
  })
  if (is.null(resized)) return(first$colours)
  window(resized, function() grDevices::replayPlot(first$recorded))$colours
}
