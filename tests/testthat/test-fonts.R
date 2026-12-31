# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Counts how often Google Fonts is asked, and "downloads" a font if there is one
fake_google_fonts <- function(has = character(), env = parent.frame()) {
  record <- new.env()
  record$asked <- character()
  testthat::local_mocked_bindings(
    download_google_font = function(family, dir) {
      record$asked <- c(record$asked, family)
      if (!family %in% has) return(FALSE)
      dir.create(dir, recursive = TRUE, showWarnings = FALSE)
      file.copy(any_font()$path, file.path(dir, "font.ttf"))
    },
    .env = env
  )
  record
}

test_that("fonts are looked for on the computer first, then on Google Fonts", {
  local_test_cache()
  google <- fake_google_fonts(has = c("On Both", "Only Online"))
  local_mocked_bindings(
    installed_fonts = function() font_table(family = "On Both", path = "/computer/both.ttf")
  )

  expect_equal(find_font("On Both")$path, "/computer/both.ttf")
  expect_length(google$asked, 0)

  online <- suppressMessages(find_font("Only Online"))
  expect_match(online$path, "fonts/Only_Online/font.ttf", fixed = TRUE)
  expect_equal(google$asked, "Only Online")

  # Kept, so it is not downloaded twice
  suppressMessages(find_font("Only Online"))
  expect_length(google$asked, 1)
})

test_that("a font that is nowhere stops, and is never swapped for another", {
  local_test_cache()
  fake_google_fonts()
  local_mocked_bindings(
    installed_fonts = function() font_table(family = "Another", path = "/computer/another.ttf")
  )
  expect_snapshot(error = TRUE, find_font("No Such Font"))
})

test_that("the plain upright style with the closest weight is chosen", {
  fonts <- font_table(
    family = "Family",
    path = c("condensed", "italic", "medium", "regular", "semibold", "bold"),
    style = c("Condensed Bold", "Bold Italic", "Medium", "Regular", "SemiBold", "Bold"),
    weight = c("bold", "bold", "medium", "normal", "semibold", "bold"),
    width = c("condensed", rep("normal", 5)),
    italic = c(FALSE, TRUE, FALSE, FALSE, FALSE, FALSE)
  )
  expect_equal(pick_style(fonts, "family", bold = TRUE)$path, "bold")
  expect_equal(pick_style(fonts, "Family", bold = FALSE)$path, "regular")
  expect_equal(pick_style(fonts[1:5, ], "Family", bold = TRUE)$path, "semibold")
})

test_that("a font without the right letters is replaced by the matching Noto font, out loud", {
  local_mocked_bindings(
    find_font = function(family, bold = FALSE) list(path = family, index = 0, family = family),
    has_letters = function(font, text) font$family == "Noto Sans Malayalam"
  )
  kochi <- "\u0d15\u0d4a\u0d1a\u0d4d\u0d1a\u0d3f"
  expect_message(font <- font_for(kochi, "Roboto"), "Noto Sans Malayalam")
  expect_equal(font$family, "Noto Sans Malayalam")
  expect_no_message(font_for(kochi, "Noto Sans Malayalam"))
  expect_error(font_for("Kochi", "Symbols"), class = "bhoopatam_error_font")
})

test_that("each script gets its own Noto font", {
  expect_equal(noto_for("\u0926\u093f\u0932\u094d\u0932\u0940"), "Noto Sans Devanagari")
  expect_equal(noto_for("\u0cac\u0cc6\u0c82\u0c97\u0cb3\u0cc2\u0cb0\u0cc1"), "Noto Sans Kannada")
  expect_equal(noto_for("\u0b9a\u0bc6\u0ba9\u0bcd\u0ba9\u0bc8"), "Noto Sans Tamil")
  # Tokyo Tower: Chinese characters with Japanese letters
  expect_equal(noto_for("\u6771\u4eac\u30bf\u30ef\u30fc"), "Noto Sans JP")
  expect_equal(noto_for("Paris"), "Noto Sans")
})

test_that("letters taken from some other font are noticed", {
  # A private character that no real font should claim
  expect_false(has_letters(any_font(), "\U10FFFD"))
  expect_true(has_letters(any_font(), "Kochi"))
})
