# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Writes a theme file with the colours it needs, and any others given
theme_file <- function(..., drop = NULL, env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".json", .local_envir = env)
  colours <- list(
    bg = "#FFFFFF", text = "#000000", road_motorway = "#111111", road_primary = "#222222",
    road_secondary = "#333333", road_tertiary = "#444444", road_residential = "#555555"
  )
  colours <- utils::modifyList(colours, list(...))
  jsonlite::write_json(colours[setdiff(names(colours), drop)], path, auto_unbox = TRUE)
  path
}

test_that("every theme can be told apart and read: sea from water, water from paper, and text", {
  themes <- list_themes()
  expect_equal(as.vector(table(themes$kind)), c(7, 5))
  for (name in themes$theme) {
    theme <- read_theme(name)
    expect_gt(contrast(theme$text, theme$bg), 4.5)
    expect_gt(contrast(theme$sea, theme$water), 1.25)
    expect_gt(contrast(theme$water, theme$bg), 1.2)
  }
})

test_that("a theme sets the colours, and single ones can be changed", {
  p <- poster(tiny_place()) + layer_sea() + theme_poster("laterite", sea = "#123456")
  picture <- look(p)
  expect_equal(colour_at(picture, p, -900, 500), "#123456")
  expect_equal(colour_at(picture, p, 0, 500), read_theme("laterite")$bg)
})

test_that("a short theme file is enough, and the rest is worked out", {
  theme <- read_theme(theme_file())
  expect_equal(theme$fade, "#FFFFFF")
  expect_equal(theme$road_path, "#555555")
  expect_equal(theme$sea, theme$water)
  expect_false(theme$water %in% c("#FFFFFF", "#000000"))
  expect_equal(read_theme(theme_file(water = "#0000FF"))$sea, "#0000FF")
})

test_that("a theme made for maptoposter works", {
  path <- theme_file(
    name = "Old", description = "From maptoposter", gradient_color = "#EEEEEE", water = "#0000FF",
    parks = "#00FF00", road_default = "#666666"
  )
  expect_equal(read_theme(path)$fade, "#EEEEEE")
})

test_that("mistakes in themes are explained", {
  local_reproducible_output(width = 100)
  broken <- withr::local_tempfile(fileext = ".json")
  writeLines("{ \"bg\": ", broken)
  expect_error(theme_poster(broken), "not a valid JSON file")
  expect_snapshot(error = TRUE, {
    theme_poster("laterit")
    theme_poster("missing.json")
    theme_poster("laterite", watr = "#0000FF")
    theme_poster("laterite", sea = "blueish")
  })
  expect_error(theme_poster(theme_file(watr = "#0000FF")), "watr")
  expect_error(theme_poster(theme_file(drop = "text")), "has no \"text\"")
})

test_that("parks do not look like water in any theme", {
  lab <- function(colour, paper) {
    rgb <- grDevices::col2rgb(c(colour, paper), alpha = TRUE) / 255
    seen <- rgb[1:3, 1] * rgb[4, 1] + rgb[1:3, 2] * (1 - rgb[4, 1])
    grDevices::convertColor(t(seen), "sRGB", "Lab")
  }
  for (name in list_themes()$theme) {
    theme <- read_theme(name)
    far <- function(other) sqrt(sum((lab(theme$parks, theme$bg) - lab(theme[[other]], theme$bg))^2))
    # A difference of about 10 is easy to see
    expect_gt(far("water"), 10, label = paste("parks against water in", name))
    expect_gt(far("sea"), 10, label = paste("parks against sea in", name))
  }
})
