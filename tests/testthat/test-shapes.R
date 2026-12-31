# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

square <- place_square(0, 0, 1000)

on_map <- function(layer, elements) onto_map(layer, from_overpass(layer, elements), square)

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

test_that("a lake with two outer shorelines keeps its island, whatever the order of its pieces", {
  # Two basins sharing the line x = 0, in pieces that run in different directions
  lake <- list(type = "relation", members = list(
    way(c(0, 0), c(400, -400), role = "outer"),
    way(c(-600, -600, 0), c(-400, 400, 400), role = "outer"),
    way(c(500, 500, 0), c(400, -400, -400), role = "outer"),
    way(c(-600, 0), c(-400, -400), role = "outer"),
    way(c(0, 500), c(400, 400), role = "outer"),
    way(c(-400, -200, -200, -400, -400), c(-100, -100, 100, 100, -100), role = "inner")
  ))
  water <- on_map("water", list(lake))

  expect_true(covers(water, -500, 0))
  expect_true(covers(water, 250, 0))
  expect_false(covers(water, -300, 0))
})

test_that("the sea is on the right-hand side of the coastline", {
  northward <- on_map("sea", list(way(c(0, 0), c(-1100, 1100))))
  expect_true(covers(northward, 500, 0))
  expect_false(covers(northward, -500, 0))

  southward <- on_map("sea", list(way(c(0, 0), c(1100, -1100))))
  expect_true(covers(southward, -500, 0))
  expect_false(covers(southward, 500, 0))
})

test_that("islands in the sea stay dry", {
  coast <- way(c(-500, -500), c(-1100, 1100))
  # Drawn anticlockwise, so its land is on the left
  island <- way(c(200, 400, 400, 200, 200), c(-100, -100, 100, 100, -100))
  sea <- on_map("sea", list(coast, island))
  expect_true(covers(sea, 0, 0))
  expect_false(covers(sea, 300, 0))
  expect_false(covers(sea, -800, 0))
})

test_that("a coastline just off the page still says which side the page is on", {
  expect_null(on_map("sea", list(way(c(1040, 1040), c(-1100, 1100)))))
  all_sea <- on_map("sea", list(way(c(-1040, -1040), c(-1100, 1100))))
  expect_true(covers(all_sea, 0, 0))
})

test_that("link roads count as the road they lead to, and unknown types as paths", {
  expect_equal(
    road_class(c("trunk_link", "motorway", "living_street", "footway", "service")),
    c("primary", "motorway", "residential", "path", "path")
  )
})
