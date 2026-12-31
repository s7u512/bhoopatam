# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

save_quietly <- function(...) suppressMessages(save_poster(...))

png_size <- function(path) {
  bytes <- readBin(path, "raw", 24)
  readBin(bytes[17:24], "integer", n = 2, endian = "big")
}

test_that("files have the exact size of the page, and the size given at save wins", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "tiny.png")

  save_quietly(poster(tiny_place()), path, dpi = 50)
  expect_equal(png_size(path), rep(round(30 / 2.54 * 50), 2), tolerance = 0.01)
  save_quietly(poster(tiny_place(), paper = "A5"), path, dpi = 50)
  expect_equal(png_size(path), round(c(14.8, 21) / 2.54 * 50), tolerance = 0.01)
  a5 <- poster(tiny_place(), paper = "A5")
  save_quietly(a5, path, paper = "A4", orientation = "landscape", dpi = 50)
  expect_equal(png_size(path), round(c(29.7, 21) / 2.54 * 50), tolerance = 0.01)
})

test_that("one poster can be saved in several formats, with its text as shapes", {
  local_any_font()
  dir <- withr::local_tempdir()
  paths <- file.path(dir, c("tiny.png", "tiny.svg", "tiny.PDF"))
  p <- make_poster(tiny_place(), sea = TRUE, water = TRUE)
  expect_equal(save_quietly(p, paths, dpi = 50), paths)

  svg <- paste(readLines(paths[2], warn = FALSE), collapse = "")
  expect_match(svg, "width='850.39pt' height='850.39pt'", fixed = TRUE)
  expect_no_match(svg, "<text")
  pdf <- readBin(paths[3], "raw", 1e6)
  expect_match(rawToChar(pdf[pdf != 0]), "/MediaBox \\[0 0 850 850\\]", useBytes = TRUE)
})

test_that("an earlier file is replaced, but not if drawing fails", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "tiny.png")
  writeLines("an earlier file", path)

  devices <- length(grDevices::dev.list())
  broken <- poster(tiny_place())
  broken$theme$bg <- "no such colour"
  expect_error(save_quietly(broken, path, dpi = 50))
  expect_equal(readLines(path), "an earlier file")
  expect_length(grDevices::dev.list(), devices)

  save_quietly(poster(tiny_place()), path, dpi = 50)
  expect_gt(file.size(path), 100)
  expect_equal(list.files(dir), "tiny.png")
})

test_that("mistakes in saving are explained, before anything is written", {
  p <- poster(tiny_place())
  withr::local_dir(withr::local_tempdir())
  expect_snapshot(error = TRUE, {
    save_poster(p, "tiny.jpg")
    save_poster(p, c("tiny.png", "no/such/folder/tiny.png"))
    save_poster(p, "tiny.png", paper = "A0", dpi = 1200)
    save_poster("Kochi", "tiny.png")
  })
  expect_length(list.files(), 0)
})

test_that("make_poster() makes the same poster as adding the parts", {
  local_any_font()
  place <- tiny_place()
  quick <- make_poster(
    place, sea = TRUE, water = TRUE, title = "Home", theme = "laterite", paper = "A5"
  )
  slow <- poster(place, paper = "A5") + layer_sea() + layer_water() + layer_roads() + layer_fade() +
    poster_title("Home") + poster_subtitle() + theme_poster("laterite")
  expect_identical(look(quick), look(slow))
  # Only roads unless more is asked for
  expect_named(make_poster(place)$layers, c("roads", "fade"))
  expect_null(make_poster(place, title = NULL)$title)
})
