# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Some font that this computer has, whatever its name, so tests do not depend on which are installed
any_font <- function() {
  font <- systemfonts::match_fonts("sans")
  list(path = font$path, index = font$index, family = "Any")
}

# Every font asked for turns out to be that one
local_any_font <- function(env = parent.frame()) {
  testthat::local_mocked_bindings(
    find_font = function(family, bold = FALSE) any_font(),
    has_letters = function(font, text) TRUE,
    .env = env
  )
}

# A table of fonts, as systemfonts gives it
font_table <- function(...) {
  rows <- data.frame(...)
  defaults <- data.frame(
    index = 0L, style = "Regular", weight = "normal", width = "normal", italic = FALSE
  )
  missing <- setdiff(names(defaults), names(rows))
  cbind(rows, defaults[rep(1, nrow(rows)), missing, drop = FALSE])
}
