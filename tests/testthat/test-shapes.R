# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

test_that("Kochi's islands are dry, and its harbour is inland water, not sea", {
  local_test_cache()
  fake_servers()
  kochi <- fetch_kochi(sea = TRUE, water = TRUE)$layers

  # Arabian Sea
  expect_true(is_wet(kochi$sea, 76.2260, 9.9680))
  expect_false(is_wet(kochi$water, 76.2260, 9.9680))
  # Harbour channel
  expect_true(is_wet(kochi$water, 76.2560, 9.9710))
  expect_false(is_wet(kochi$sea, 76.2560, 9.9710))
  # Fort Kochi and Willingdon Island
  for (shape in kochi[c("sea", "water")]) {
    expect_false(is_wet(shape, 76.2430, 9.9600))
    expect_false(is_wet(shape, 76.2650, 9.9660))
  }
})

test_that("types of road are matched to ours, and what is not a road is left out", {
  expect_equal(
    road_class(
      c("trunk", "motorway", "minor", "path", "service", "path", "rail", "minor_construction"),
      c("", "", "", "footway", "", "platform", "rail", "")
    ),
    c("primary", "motorway", "residential", "path", "path", NA, NA, NA)
  )
})

test_that("roads in several parts are kept whole", {
  one <- sf::st_linestring(cbind(c(0, 1), 0))
  two <- sf::st_multilinestring(list(cbind(c(0, 1), 1), cbind(c(0, 1), 2)))
  mixed <- sf::st_geometrycollection(list(one, sf::st_point(c(5, 5))))
  roads <- sf::st_sf(class = c("a", "b", "c"), geometry = sf::st_sfc(one, two, mixed))
  lines <- single_lines(roads)
  expect_equal(lines$class, c("a", "b", "b", "c"))
  expect_equal(sum(sf::st_length(lines)), 4)
})

test_that("a tile whose roads are all outside its edges has none", {
  box <- tile_box(100, 100)
  corner <- sf::st_bbox(box)[c("xmin", "ymin")]
  road <- function(x) {
    line <- sf::st_linestring(cbind(corner[1] + x, corner[2] + c(10, 20)))
    list(class = "primary", subclass = "", shapes = sf::st_sfc(line))
  }
  expect_null(cut_roads(road(-5), box))
  expect_equal(cut_roads(road(5), box)$class, "primary")
})

test_that("lines left over from cutting areas are dropped without a fuss", {
  mixed <- c(tile_box(1, 1), sf::st_sfc(sf::st_linestring(cbind(0:1, 0:1))))
  expect_no_warning(areas <- only_polygons(mixed))
  expect_length(areas, 1)
  expect_length(only_polygons(mixed[2]), 0)
})

test_that("the roads of many tiles are joined correctly, and quickly", {
  piece <- function(i, lines = 1) {
    shapes <- lapply(seq_len(lines), function(j) sf::st_linestring(cbind(c(i, i + 1), j)))
    sf::st_sf(class = rep(c("primary", "path"), length.out = lines), geometry = sf::st_sfc(shapes))
  }
  few <- lapply(1:3, piece, lines = 3)
  expect_equal(join_roads(few), do.call(rbind, few), ignore_attr = TRUE)

  skip_on_cran()
  many <- lapply(1:600, piece, lines = 300)
  # Under a second here, and almost 50 with rbind()
  expect_lt(system.time(join_roads(many))[["elapsed"]], 5)
})
