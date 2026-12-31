# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

malayalam <- "\u0d15\u0d4a\u0d1a\u0d4d\u0d1a\u0d3f"

named_place <- function() {
  place <- tiny_place()
  place$local_names <- c(ml = malayalam, hi = "\u0915\u094b\u091a\u0940")
  place
}

test_that("titles and subtitles use the words asked for", {
  local_any_font()
  place <- named_place()
  words <- function(part) (poster(place) + part)[[part$kind]]$words

  expect_equal(words(poster_title()), "TINY")
  expect_equal(words(poster_title("local", language = "ml")), malayalam)
  expect_equal(words(poster_title("Home", caps = FALSE)), "Home")
  expect_equal(words(poster_subtitle()), "INDIA")
  expect_equal(words(poster_subtitle("name")), "TINY")
  expect_equal(words(poster_subtitle(malayalam)), malayalam)
  expect_null(words(poster_subtitle(NULL)))
})

test_that("only Latin text is capitalised and spaced out", {
  expect_true(is_latin("S\u00e3o Paulo"))
  expect_true(is_latin("2026"))
  expect_false(is_latin(malayalam))
  expect_false(is_latin("\u041c\u043e\u0441\u043a\u0432\u0430"))
})

test_that("names that are not known are explained", {
  local_any_font()
  place <- named_place()
  nowhere <- place
  nowhere$country <- NA_character_
  expect_snapshot(error = TRUE, {
    poster_title("local")
    poster(place) + poster_title("local", language = "ta")
    poster(nowhere) + poster_subtitle()
    poster_title(size = "big")
  })
})

test_that("Malayalam letters are joined", {
  font <- pick_style(installed_fonts(), "Noto Sans Malayalam", bold = TRUE)
  skip_if(is.null(font), "Noto Sans Malayalam is not installed")
  # The double "cha" is typed as three characters, and drawn as one
  expect_equal(nrow(shape_line("\u0d1a\u0d4d\u0d1a", font, 40)$shape), 1)
  expect_true(has_letters(font, malayalam))
})

# How much of a strip of the page is not the colour of the paper. All in cm from the bottom left.
ink_in <- function(picture, poster, x, y) {
  columns <- ceiling(x / poster$width * ncol(picture))
  rows <- ceiling((1 - rev(y) / poster$height) * nrow(picture))
  strip <- picture[seq(rows[1], rows[2]), seq(max(1, columns[1]), columns[2])]
  paper <- grDevices::col2rgb(picture[nrow(picture) / 2, 1])[, 1]
  # The glow around letters has the colour of the paper, but rounding can shift it by a step or two
  mean(apply(abs(grDevices::col2rgb(strip) - paper), 2, max) > 4)
}

test_that("letters that hang low do not touch the line under the title", {
  local_any_font()
  p <- poster(tiny_place()) +
    poster_title("gypq", caps = FALSE) +
    poster_subtitle("gypq", caps = FALSE)
  picture <- look(p, dpi = 100)
  expect_equal(ink_in(picture, p, x = c(8, 22), y = c(3.85, 4)), 0)
  expect_gt(ink_in(picture, p, x = c(8, 22), y = c(4.1, 5)), 0)
  # Nor do the tall letters under it
  expect_equal(ink_in(picture, p, x = c(8, 22), y = c(3.5, 3.65)), 0)
})

test_that("a long title is made smaller to fit the page", {
  local_any_font()
  p <- poster(tiny_place()) + poster_title("A Very Long Name for Such a Tiny City Indeed")
  picture <- look(p)
  expect_equal(ink_in(picture, p, x = c(0, 2.2), y = c(4, 6)), 0)
  expect_equal(ink_in(picture, p, x = c(27.8, 30), y = c(4, 6)), 0)
  expect_gt(ink_in(picture, p, x = c(3, 27), y = c(4, 6)), 0)
})

test_that("text follows the size of the page, unless a size is given", {
  local_any_font()
  height <- function(...) {
    p <- poster(tiny_place(), ...) + poster_title("H")
    outline <- fitted_outline("H", any_font(), 40 * short_side(p) / 30, p)
    max(outline$y) / short_side(p)
  }
  expect_equal(height(paper = "A5"), height(paper = "A1"), tolerance = 0.02)
})

test_that("text has a glow in the colour of the paper, so the map does not run into it", {
  local_any_font()
  place <- tiny_place()
  place$layers$sea <- place_square(0, 0, 1000)
  p <- poster(place) + layer_sea()
  p$theme$bg <- "#FF00FF"
  brightest <- function(p) {
    picture <- look(p, dpi = 60)
    rows <- ceiling(seq(0.80, 0.95, 0.002) * nrow(picture))
    max(grDevices::col2rgb(picture[rows, ])["red", ])
  }
  expect_gt(brightest(p + poster_title("Kochi")), brightest(p) + 60)
})

test_that("the credit is readable even if the theme's text is not", {
  theme <- read_theme("bhoopatam_light")
  expect_equal(readable_ink(theme), theme$text)
  theme$text <- theme$bg
  expect_gt(contrast(readable_ink(theme), theme$bg), 4.5)
})

test_that("the subtitle can be the country's name in another language", {
  local_any_font()
  kannada <- "\u0cad\u0cbe\u0cb0\u0ca4"
  words <- function(place, language) {
    (poster(place) + poster_subtitle("local", language = language))$subtitle$words
  }
  # By its code if it is known, and by its name if not
  place <- tiny_place()
  expect_equal(words(place, "kn"), kannada)
  place$country <- "A name that is in no list"
  place$country_code <- "IN"
  expect_equal(words(place, "kn"), kannada)
  p <- make_poster(named_place(), title = "local", subtitle = "local", language = "ml")
  expect_equal(c(p$title$words, p$subtitle$words), c(malayalam, "\u0d07\u0d28\u0d4d\u0d24\u0d4d\u0d2f"))

  expect_snapshot(error = TRUE, {
    poster_subtitle("local")
    poster(tiny_place()) + poster_subtitle("local", language = "xx")
  })
})

test_that("the country's code is kept when a place is fetched and moved", {
  local_test_cache()
  coded <- sub("\"country\": \"India\"", "\"country\": \"India\", \"country_code\": \"in\"", kochi_place)
  fake_servers(list(place = coded))
  kochi <- fetch_kochi()
  expect_equal(kochi$country_code, "IN")
  expect_equal(suppressMessages(move_place(kochi, north = 100))$country_code, "IN")
})

test_that("a language on its own gives the local name", {
  local_any_font()
  place <- named_place()
  india <- "\u0d07\u0d28\u0d4d\u0d24\u0d4d\u0d2f"
  p <- poster(place) + poster_title(language = "ml") + poster_subtitle(language = "ml")
  expect_equal(c(p$title$words, p$subtitle$words), c(malayalam, india))

  # In make_poster() it covers both, but not what was typed
  p <- make_poster(place, language = "ml")
  expect_equal(c(p$title$words, p$subtitle$words), c(malayalam, india))
  p <- make_poster(place, language = "ml", subtitle = "country")
  expect_equal(c(p$title$words, p$subtitle$words), c(malayalam, "INDIA"))
})

test_that("the main name is used where it is in the only language of the country", {
  malaga <- list(name = "Malaga", main_name = "M\u00e1laga", country = "Spain", country_code = "ES")
  expect_equal(local_name(malaga, "es"), "M\u00e1laga")
  expect_error(local_name(malaga, "ca"), class = "bhoopatam_error_no_name")
  # A name of its own comes first
  expect_equal(local_name(c(malaga, list(local_names = c(es = "Otra"))), "es"), "Otra")
  # India has several languages, and its main names are often English
  mumbai <- list(name = "Mumbai", main_name = "Mumbai", country = "India", country_code = "IN")
  expect_error(local_name(mumbai, "hi"), class = "bhoopatam_error_no_name")
  # Not known for places typed by hand
  expect_error(local_name(list(name = "Home", country = NA_character_), "es"), class = "bhoopatam_error_no_name")
})
