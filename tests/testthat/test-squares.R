# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

harbour <- function(layer) {
  jsonlite::fromJSON(test_data(paste0("kochi-", layer, ".json")), simplifyVector = FALSE)$elements
}

test_that("a map joined from squares is the same as one made in one piece", {
  page <- place_square(9.9679, 76.2444, 2500)
  squares <- squares_for(9.9679, 76.2444, 2500)
  expect_gt(nrow(squares), 1)
  for (layer in c("water", "sea")) {
    shapes <- from_overpass(layer, harbour(layer))
    whole <- onto_map(layer, shapes, page)
    joined <- onto_map(layer, join_squares(cut_into_squares(shapes, squares)), page)
    different <- sum(sf::st_area(sf::st_sym_difference(whole, joined)))
    # Less than ten square metres, on a map of 25 square kilometres
    expect_lt(as.numeric(different), 10)
    # A gap along a seam would add edges
    outline <- function(shape) as.numeric(sf::st_length(sf::st_boundary(sf::st_union(shape))))
    expect_equal(outline(joined), outline(whole), tolerance = 0.001)
  }
})

test_that("a road that crosses squares is only drawn once", {
  roads <- from_overpass("roads_driving", harbour("roads_driving"))
  squares <- squares_for(9.9679, 76.2444, 2500)
  pieces <- cut_into_squares(roads, squares)
  expect_gt(sum(vapply(pieces, function(p) NROW(p), 0L)), nrow(roads))
  expect_setequal(join_squares(pieces)$id, roads$id)
  expect_false(anyDuplicated(join_squares(pieces)$id) > 0)
})

test_that("the squares cover the whole map, on both sides of the equator", {
  for (place in list(c(9.97, 76.24), c(-33.87, 151.21), c(0.01, -0.01), c(60.17, 24.94))) {
    page <- sf::st_bbox(sf::st_transform(place_square(place[1], place[2], 10000), 4326))
    boxes <- do.call(rbind, square_boxes(squares_for(place[1], place[2], 10000)))
    expect_lte(min(boxes[, "xmin"]), page[["xmin"]])
    expect_lte(min(boxes[, "ymin"]), page[["ymin"]])
    expect_gte(max(boxes[, "xmax"]), page[["xmax"]])
    expect_gte(max(boxes[, "ymax"]), page[["ymax"]])
  }
})

test_that("neighbouring squares are asked for together, and only those", {
  area <- function(boxes) {
    sum(vapply(boxes, function(b) (b[["xmax"]] - b[["xmin"]]) * (b[["ymax"]] - b[["ymin"]]), 0))
  }
  block <- expand.grid(row = 1:4, column = 1:5)
  expect_length(merged_boxes(block), 1)
  # An L shape, as when a map moves north and east
  corner <- block[block$row == 4 | block$column == 5, ]
  expect_lte(length(merged_boxes(corner)), 2)
  expect_equal(area(merged_boxes(corner)), nrow(corner) * square_width^2)
})

test_that("moving or zooming only downloads the new part", {
  local_test_cache()
  servers <- fake_servers()
  asked <- list()
  original <- fetch_overpass
  local_mocked_bindings(fetch_overpass = function(layer, boxes) {
    asked[[length(asked) + 1]] <<- boxes
    original(layer, boxes)
  })
  get <- function(lat, lon, distance) {
    suppressMessages(fetch_place(lat, lon, "Kochi", distance = distance))
  }

  get(9.975, 76.225, 5000)
  first <- asked[[1]]
  # Closer in: everything is there already
  get(9.975, 76.225, 2000)
  get(9.98, 76.23, 2000)
  expect_length(asked, 1)
  # North by one square: only one more row
  expect_message(fetch_place(10.025, 76.225, "Kochi", distance = 5000), "new part of the roads")
  expect_length(asked, 2)
  expect_equal(asked[[2]][[1]][["ymin"]], first[[1]][["ymax"]])
})
