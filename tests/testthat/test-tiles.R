# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

test_that("no gaps are left in the water where tiles meet", {
  local_test_cache()
  fake_servers()
  water <- fetch_kochi(water = TRUE)$layers$water
  square <- place_square(9.9679032, 76.2444378, 2500)
  tiles <- tiles_for(9.9679032, 76.2444378, 2500)
  # Points along the edges between tiles, and 3 metres to each side of them
  edges <- unique(tiles$x)[-1] * tile_width - world_width / 2
  y <- seq(1110000, 1116000, by = 20)
  wet <- function(shift) {
    at <- expand.grid(x = edges + shift, y = y)
    points <- sf::st_as_sf(at, coords = c("x", "y"), crs = 3857)
    lengths(sf::st_intersects(sf::st_transform(points, sf::st_crs(square)), water)) > 0
  }
  between <- wet(-3) & wet(3)
  expect_gt(sum(between), 20)
  expect_true(all(wet(0)[between]))
})

test_that("the tiles cover the whole map, on both sides of the equator", {
  for (place in list(c(9.97, 76.24), c(-33.87, 151.21), c(0.01, -0.01), c(60.17, 24.94))) {
    page <- sf::st_bbox(sf::st_transform(place_square(place[1], place[2], 10000), 3857))
    tiles <- tiles_for(place[1], place[2], 10000)
    boxes <- do.call(rbind, Map(function(x, y) sf::st_bbox(tile_box(x, y)), tiles$x, tiles$y))
    expect_lte(min(boxes[, "xmin"]), page[["xmin"]])
    expect_lte(min(boxes[, "ymin"]), page[["ymin"]])
    expect_gte(max(boxes[, "xmax"]), page[["xmax"]])
    expect_gte(max(boxes[, "ymax"]), page[["ymax"]])
  }
})

test_that("moving or zooming only downloads the new part", {
  local_test_cache()
  servers <- fake_servers()
  tiles <- function() sum(servers$asked == "tile")
  get <- function(lat, lon, distance) {
    suppressMessages(fetch_place(lat, lon, "Kochi", distance = distance))
  }
  get(9.975, 76.225, 5000)
  first <- tiles()
  # Closer in: everything is there already
  get(9.975, 76.225, 2000)
  get(9.98, 76.23, 2000)
  expect_equal(tiles(), first)
  # North by one tile: only one more row
  expect_message(fetch_place(9.975 + 0.0217, 76.225, "Kochi", distance = 5000), "new part of the map")
  expect_equal(tiles() - first, length(unique(tiles_for(9.975, 76.225, 5000)$x)))
})
