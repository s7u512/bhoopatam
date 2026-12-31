# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

fake_place <- function(...) {
  suppressMessages(fetch_place(9.975, 76.225, "Kochi", "India", distance = 4000, ...))
}

test_that("a map can be moved by coordinates, by metres, and closer", {
  local_test_cache()
  fake_servers()
  kochi <- fake_place(sea = TRUE)
  move <- function(...) suppressMessages(move_place(kochi, ...))
  frame <- function(place) c(place$lat, place$lon, place$distance)

  expect_equal(frame(move(9.96, 76.25)), c(9.96, 76.25, 4000))
  expect_equal(frame(move("9.96, 76.25", zoom = 2)), c(9.96, 76.25, 2000))
  expect_equal(frame(move(distance = 3000)), c(9.975, 76.225, 3000))

  there <- move(north = 1000, east = -500)
  expect_equal(km_between(there$lat, there$lon, 9.975, 76.225), sqrt(1 + 0.25), tolerance = 0.01)
  expect_gt(there$lat, kochi$lat)
  expect_lt(there$lon, kochi$lon)

  expect_match(format(move(zoom = 1.5))[1], ", 2.67 km", fixed = TRUE)

  # The rest stays, and so does the original
  expect_equal(there$name, "Kochi")
  expect_equal(there$local_names, kochi$local_names)
  expect_named(there$layers, c("roads", "sea"))
  expect_equal(kochi$lat, 9.975)
  expect_identical(move_place(kochi), kochi)
})

test_that("zooming in downloads nothing", {
  local_test_cache()
  servers <- fake_servers()
  kochi <- fake_place()
  before <- length(servers$asked)
  move_place(kochi, zoom = 3, north = 500)
  expect_length(servers$asked, before)
})

test_that("moving far from the place is pointed out, also in several steps", {
  local_test_cache()
  fake_servers()
  kochi <- fake_place()
  halfway <- suppressMessages(move_place(kochi, north = 40000))
  expect_warning(
    suppressMessages(move_place(halfway, north = 40000)),
    class = "bhoopatam_warning_far"
  )
})

test_that("mistakes in moving are explained", {
  local_test_cache()
  fake_servers()
  kochi <- fake_place()
  expect_snapshot(error = TRUE, {
    move_place(kochi, 9.96)
    move_place(kochi, "near the port")
    move_place(kochi, zoom = 100)
    move_place(kochi, zoom = -0.5)
    move_place(move_place(kochi, distance = 500), zoom = 2)
    move_place(kochi, zoom = 2, distance = 2000)
    move_place(kochi, south = 200)
    move_place("Kochi", north = 200)
  })
})

test_that("a poster keeps its design when its frame or page changes", {
  local_test_cache()
  local_any_font()
  fake_servers()
  p <- make_poster(fake_place(sea = TRUE), sea = TRUE, title = "Home", theme = "laterite")
  new <- update_poster(p, zoom = 2, paper = "A5")
  expect_equal(new$place$distance, 2000)
  expect_equal(c(new$width, new$height), c(14.8, 21))
  same <- c("layers", "title", "subtitle", "theme")
  expect_equal(new[same], p[same])
  expect_equal(p$place$distance, 4000)
})

test_that("a design can be used for another place, and its title follows", {
  local_any_font()
  home <- tiny_place()
  home$local_names <- c(ml = "\u0d35\u0d40\u0d1f\u0d4d")
  other <- home
  other$name <- "Elsewhere"
  other$local_names <- c(ml = "\u0d26\u0d42\u0d30\u0d46")

  local <- update_poster(
    make_poster(home, sea = TRUE, title = "local", language = "ml", subtitle = "name"),
    place = other
  )
  expect_equal(local$title$words, other$local_names[["ml"]])
  expect_equal(local$subtitle$words, "ELSEWHERE")
  typed <- update_poster(make_poster(home, title = "My Town"), place = other)
  expect_equal(typed$title$words, "MY TOWN")

  # The new place needs the layers that the poster shows
  rlang::local_interactive(FALSE)
  expect_error(
    update_poster(make_poster(home, sea = TRUE), place = tiny_place("roads")),
    class = "bhoopatam_error_missing_layer"
  )
})

test_that("each update of the frame goes on from the last poster shown", {
  local_test_cache()
  local_any_font()
  fake_servers()
  seen$last <- NULL
  withr::defer(seen$last <- NULL)
  expect_snapshot(error = TRUE, update_frame(north = 500))

  p <- make_poster(fake_place(sea = TRUE), sea = TRUE, theme = "laterite", paper = "A5")
  preview(p, c(200, 200))
  south <- function() suppressMessages(update_frame(north = -500))
  km_south <- function(poster) (p$place$lat - poster$place$lat) * 111
  first <- south()
  expect_equal(km_south(first), 0.5, tolerance = 0.02)
  expect_equal(km_south(south()), 1, tolerance = 0.02)
  expect_message(update_frame(9.96, 76.25, zoom = 2), "Centre: 9.9600, 76.2500. Reach: 2 km", fixed = TRUE)

  # The design stays, and so do the user's own posters
  kept <- last_poster()
  expect_equal(kept$place$distance, 2000)
  same <- c("layers", "title", "subtitle", "theme", "width", "height")
  expect_equal(kept[same], p[same])
  expect_equal(p$place$lat, 9.975)
  expect_equal(km_south(first), 0.5, tolerance = 0.02)

  # A mistake does not lose the view
  expect_error(update_frame(zoom = 100), "would show")
  expect_equal(last_poster(), kept)
  expect_snapshot(error = TRUE, update_frame(p, north = 500))
})

test_that("the zooms that an error suggests do work", {
  for (now in c(700, 6666.7, 10000, 13000)) {
    message <- tryCatch(new_distance(now, 1000, NULL), error = conditionMessage)
    limits <- as.numeric(strsplit(sub(".*can be from ([0-9.]+) to ([0-9.]+)\\..*", "\\1 \\2", message), " ")[[1]])
    expect_gte(new_distance(now, limits[2], NULL), 500)
    expect_lte(new_distance(now, limits[1], NULL), widest)
  }
  expect_error(new_distance(widest, 0.5, NULL), "already as wide")
})

test_that("a move can be added with +, and leaves the last poster shown alone", {
  local_test_cache()
  local_any_font()
  fake_servers()
  seen$last <- NULL
  withr::defer(seen$last <- NULL)
  p <- make_poster(fake_place(sea = TRUE), sea = TRUE)
  moved <- p + theme_poster("blueprint") + poster_frame(east = 500) + poster_frame(east = 500, zoom = 2)
  expect_equal(km_between(moved$place$lat, moved$place$lon, 9.975, 76.225), 1, tolerance = 0.01)
  expect_equal(moved$place$distance, 2000)
  expect_equal(moved$theme, (p + theme_poster("blueprint"))$theme)
  expect_equal((p + poster_frame(9.96, 76.25))$place$lat, 9.96)
  expect_null(seen$last)
  expect_snapshot(error = TRUE, p + p)
})
