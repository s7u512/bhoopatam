# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

theme <- read_theme("bhoopatam_dark")

test_that("roads run over water and sea, whatever order the layers are added in", {
  place <- tiny_place()
  one <- poster(place) + layer_roads(width = 5) + layer_water() + layer_sea()
  other <- poster(place) + layer_sea() + layer_water() + layer_roads(width = 5)
  picture <- look(one)
  expect_equal(colour_at(picture, one, 500, 0), theme$road_motorway)
  expect_identical(picture, look(other))
})

test_that("the sea fades into inland water, and only near where they meet", {
  place <- tiny_place()
  blended <- poster(place) + layer_sea() + layer_water()
  picture <- look(blended)
  expect_equal(colour_at(picture, blended, -950, 900), theme$sea)
  expect_equal(colour_at(picture, blended, 900, 0), theme$water)
  expect_false(colour_at(picture, blended, -480, 0) %in% c(theme$sea, theme$water))
  expect_false(colour_at(picture, blended, -520, 0) %in% c(theme$sea, theme$water))
  # Land beside the river mouth stays land
  expect_equal(colour_at(picture, blended, -450, 200), theme$bg)

  plain <- poster(place) + layer_sea(blend = FALSE) + layer_water()
  picture <- look(plain)
  expect_equal(colour_at(picture, plain, -480, 0), theme$water)
  expect_equal(colour_at(picture, plain, -520, 0), theme$sea)
})

test_that("a wider opening gets a longer fade, up to a limit", {
  reach <- function(width) {
    box <- function(x1, x2, y) {
      sf::st_sfc(sf::st_polygon(list(cbind(c(x1, x2, x2, x1, x1), c(-y, -y, y, y, -y)))))
    }
    sea <- box(-9000, 0, 9000)
    river <- box(0, 9000, width / 2)
    inland <- Filter(
      function(s) sf::st_bbox(s$shape)[["xmin"]] > -1,
      blend_shapes(sea, river, "#000000", "#FFFFFF")
    )
    max(vapply(inland, function(s) sf::st_bbox(s$shape)[["xmax"]], 0))
  }
  expect_gt(reach(300), reach(100) * 2)
  expect_lt(reach(3000), blend_max + 10)
})

test_that("a lake that does not reach the sea keeps its own colour", {
  square <- sf::st_sfc(sf::st_polygon(list(cbind(c(0, 1, 1, 0, 0), c(0, 0, 1, 1, 0)))) * 100)
  expect_length(blend_shapes(square, square + c(500, 0), "#000000", "#FFFFFF"), 0)
})

test_that("lines get thinner with distance and thicker close up, within a limit", {
  expect_equal(distance_factor(10000), 1)
  expect_lt(distance_factor(20000), 1)
  expect_gt(distance_factor(5000), 1)
  expect_equal(distance_factor(500), distance_factor(1000))
})

test_that("the longer side shows the full distance, and nothing is stretched", {
  place <- tiny_place()
  for (side in c("portrait", "landscape")) {
    page <- poster(place, paper = "A5", orientation = side)
    view <- map_viewport(page)
    metres <- c(diff(view$xscale), diff(view$yscale))
    expect_equal(max(metres), 2000)
    expect_equal(metres[1] / page$width, metres[2] / page$height)
  }
})

test_that("the credit and the stamp are on every poster, over whatever is there", {
  place <- tiny_place()
  for (p in list(poster(place), poster(place) + layer_sea() + layer_fade(strength = 1))) {
    picture <- look(p, dpi = 100)
    size <- nrow(picture)
    colours <- function(rows, columns) {
      length(unique(c(picture[ceiling(rows * size), ceiling(columns * size)])))
    }
    expect_gt(colours(seq(0.956, 0.98, 0.002), seq(0.956, 0.98, 0.002)), 1)
    expect_gt(colours(seq(0.956, 0.98, 0.001), seq(0.7, 0.94, 0.001)), 1)
  }
})

test_that("a layer that must be downloaded stops with the fix, or is downloaded if allowed", {
  local_test_cache()
  servers <- fake_servers()
  kochi <- fetch_kochi()
  rlang::local_interactive(FALSE)

  # Its tiles are kept, so there is nothing to download
  servers$asked <- character()
  expect_false(is.null((poster(kochi) + layer_sea())$place$layers$sea))
  expect_length(servers$asked, 0)

  suppressMessages(cache_clear())
  expect_snapshot(error = TRUE, {
    poster(kochi) + layer_sea()
    poster(kochi) + layer_roads("all")
  })
  p <- suppressMessages(poster(kochi, download = TRUE) + layer_sea())
  expect_true("tile" %in% servers$asked)
  expect_false(is.null(p$place$layers$sea))
})

test_that("a place without a sea can still be drawn with one asked for", {
  place <- tiny_place()
  place$layers["sea"] <- list(NULL)
  p <- poster(place) + layer_sea() + layer_water()
  expect_equal(colour_at(look(p), p, -900, 500), theme$bg)
})

test_that("leaving out inland water beside the sea is mentioned", {
  place <- tiny_place()
  place$name <- "Mentioned"
  p <- poster(place) + layer_sea()
  expect_message(draw_on_nothing(p), "Harbours and backwaters")
  expect_no_message(draw_on_nothing(poster(place) + layer_sea() + layer_water()))
})

test_that("mistakes in pages and layers are explained", {
  place <- tiny_place()
  expect_snapshot(error = TRUE, {
    poster("Kochi")
    poster(place, paper = "A9")
    poster(place, paper = "A4", width = 20)
    poster(place, width = 1)
    poster(place) + 1
    layer_roads(width = 0)
    layer_fade(reach = 12)
  })
})

test_that("page sizes can be given in other units", {
  place <- tiny_place()
  in_mm <- poster(place, width = 200, height = 300, units = "mm")
  expect_equal(c(in_mm$width, in_mm$height), c(20, 30))
  expect_equal(poster(place, width = 10, units = "in")$height, 30)
})

painted <- function(colours) grDevices::col2rgb(colours, alpha = TRUE)["alpha", ] > 0

test_that("the preview fills its window, also after the window is resized", {
  p <- poster(tiny_place()) + layer_sea()
  for (shape in list(preview(p, c(600, 300)), preview(p, c(600, 300), resized = c(300, 500)))) {
    expect_true(all(painted(shape[c(1, nrow(shape)), ])))
    expect_true(all(painted(shape[, c(1, ncol(shape))])))
    # Still a map of the same place: the sea is on the left, and the land on the right
    middle <- shape[round(nrow(shape) * 0.4), ]
    expect_equal(c(grDevices::col2rgb(middle[5])), c(grDevices::col2rgb(theme$sea)))
    expect_equal(c(grDevices::col2rgb(middle[length(middle) - 5])), c(grDevices::col2rgb(theme$bg)))
  }
})

test_that("a page whose size was chosen keeps its shape, with nothing painted around it", {
  p <- poster(tiny_place(), width = 20, height = 20) + layer_sea()
  window <- preview(p, c(600, 300))
  expect_equal(range(which(painted(window[150, ]))), c(151, 450), tolerance = 0.01)
})

test_that("footpaths can be left out of a map that has them", {
  place <- tiny_place()
  place$road_type <- "all"
  place$layers$roads$class <- "path"
  middle <- function(roads) {
    p <- poster(place) + layer_roads(roads, width = 5)
    colour_at(look(p), p, 500, 500)
  }
  expect_false(middle("all") == middle("driving"))
})

test_that("the fade comes in equally from every edge, whatever the shape of the page", {
  place <- tiny_place()
  place$layers$sea <- place_square(0, 0, 1000)
  for (side in c("portrait", "landscape")) {
    p <- poster(place, paper = "A5", orientation = side) + layer_sea() + layer_fade()
    picture <- look(p, dpi = 100)
    half <- half_page(p)
    per_cm <- 2 * half[1] / p$width
    at <- function(x, y) grDevices::col2rgb(colour_at(picture, p, x, y))[, 1]
    expect_equal(at(0, 0), grDevices::col2rgb(p$theme$sea)[, 1], ignore_attr = TRUE)
    for (cm in c(0.5, 2)) {
      inside <- half - cm * per_cm
      edges <- cbind(at(-inside[1], 0), at(inside[1], 0), at(0, -inside[2]), at(0, inside[2]))
      expect_lt(max(abs(edges - edges[, 1])), 6)
      expect_gt(max(abs(edges[, 1] - at(0, 0))), 10)
    }
  }
})

test_that("make_poster() can fetch a place from its name, its coordinates, or both", {
  local_test_cache()
  local_any_font()
  servers <- fake_servers()
  make <- function(...) suppressMessages(make_poster(...))

  p <- make("Kochi, India", sea = TRUE)
  expect_match(servers$urls[1], "search?q=Kochi%2C%20India", fixed = TRUE)
  expect_equal(p$place$distance, 10000)
  expect_named(p$place$layers, c("roads", "sea"))
  expect_equal(make("9.95, 76.25")$place$lat, 9.95)
  both <- make("9.95, 76.25, Fort Kochi, India", roads = "all")$place
  expect_equal(c(both$lat, both$lon), c(9.95, 76.25))
  expect_equal(both$road_type, "all")
  # One number is part of a name
  expect_equal(place_parts("21, Jump Street"), list("21", "Jump Street"))

  expect_snapshot(error = TRUE, {
    make_poster("Mumbai", "India")
    make_poster(c("Mumbai", "India"))
  })
})
