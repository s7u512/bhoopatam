# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Finding fonts by name: on the computer first, then on Google Fonts.

default_font <- "Noto Sans"

# Returns list(path, index, family)
find_font <- function(family, bold = FALSE) {
  font <- pick_style(installed_fonts(), family, bold)
  if (is.null(font)) font <- pick_style(google_font(family), family, bold)
  if (!is.null(font)) return(font)
  cli::cli_abort(
    c(
      "Could not get the font {.val {family}}.",
      "x" = "It is not on this computer, and it could not be downloaded from Google Fonts.",
      "i" = "Check its spelling and your internet connection, or choose another font."
    ),
    class = c("bhoopatam_error_font", "bhoopatam_error"),
    call = NULL
  )
}

installed_fonts <- function() systemfonts::system_fonts()

# The upright style of a family whose weight is closest to regular or bold, or NULL
pick_style <- function(fonts, family, bold) {
  usual_width <- is.na(fonts$width) | fonts$width == "normal"
  fonts <- fonts[tolower(fonts$family) == tolower(family) & !fonts$italic & usual_width, ]
  if (nrow(fonts) == 0) return(NULL)
  weights <- c(
    "thin", "ultralight", "light", "normal", "medium", "semibold", "bold", "ultrabold", "heavy"
  )
  wanted <- match(if (bold) "bold" else "normal", weights)
  weight <- match(as.character(fonts$weight), weights)
  weight[is.na(weight)] <- match("normal", weights)
  # Some families have several styles of the same weight, so prefer the one with the plain name
  plain <- tolower(fonts$style) == if (bold) "bold" else "regular"
  best <- order(abs(weight - wanted), !plain)[1]
  list(path = fonts$path[best], index = fonts$index[best], family = family)
}

# The family's styles from Google Fonts, kept in the cache. No rows if it could not be fetched.
google_font <- function(family) {
  dir <- cache_dir("fonts", gsub("[^A-Za-z0-9]+", "_", family))
  files <- function() list.files(dir, pattern = "\\.(ttf|otf)$", full.names = TRUE)
  if (length(files()) == 0) {
    cli::cli_inform("Looking for the font {.val {family}} on Google Fonts.")
    if (!download_google_font(family, dir)) unlink(dir, recursive = TRUE)
  }
  found <- do.call(rbind, lapply(files(), function(path) {
    info <- systemfonts::font_info(path = path)
    data.frame(
      path = path, index = 0L, family = family, style = info$style,
      weight = as.character(info$weight), width = as.character(info$width), italic = info$italic
    )
  }))
  found %||% data.frame(
    path = character(), index = integer(), family = character(), style = character(),
    weight = character(), width = character(), italic = logical()
  )
}

download_google_font <- function(family, dir) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  isTRUE(tryCatch(
    suppressWarnings(systemfonts::get_from_google_fonts(family, dir = dir)),
    error = function(e) FALSE
  ))
}

# The first and last character of each script, and the font to use for it if the chosen one lacks
# its letters
script_fonts <- data.frame(
  from = c(
    0x0370, 0x0530, 0x0590, 0x0600, 0x0900, 0x0980, 0x0A00, 0x0A80, 0x0B00, 0x0B80, 0x0C00, 0x0C80,
    0x0D00, 0x0D80, 0x0E00, 0x0E80, 0x0F00, 0x1000, 0x10A0, 0x1200, 0x1780, 0x1C50, 0x3040, 0xAC00,
    0x4E00, 0xABC0
  ),
  to = c(
    0x052F, 0x058F, 0x05FF, 0x077F, 0x097F, 0x09FF, 0x0A7F, 0x0AFF, 0x0B7F, 0x0BFF, 0x0C7F, 0x0CFF,
    0x0D7F, 0x0DFF, 0x0E7F, 0x0EFF, 0x0FFF, 0x109F, 0x10FF, 0x139F, 0x17FF, 0x1C7F, 0x30FF, 0xD7AF,
    0x9FFF, 0xABFF
  ),
  font = c(
    "Noto Sans", "Noto Sans Armenian", "Noto Sans Hebrew", "Noto Sans Arabic",
    "Noto Sans Devanagari", "Noto Sans Bengali", "Noto Sans Gurmukhi", "Noto Sans Gujarati",
    "Noto Sans Oriya", "Noto Sans Tamil", "Noto Sans Telugu", "Noto Sans Kannada",
    "Noto Sans Malayalam", "Noto Sans Sinhala", "Noto Sans Thai", "Noto Sans Lao",
    "Noto Serif Tibetan", "Noto Sans Myanmar", "Noto Sans Georgian", "Noto Sans Ethiopic",
    "Noto Sans Khmer", "Noto Sans Ol Chiki", "Noto Sans JP", "Noto Sans KR", "Noto Sans SC",
    "Noto Sans Meetei Mayek"
  )
)

# The matching Noto font for some text. The order of the table matters: Japanese text usually has
# Chinese characters in it too, so Japanese and Korean come first.
noto_for <- function(text) {
  codes <- utf8ToInt(text)
  for (i in seq_len(nrow(script_fonts))) {
    if (any(codes >= script_fonts$from[i] & codes <= script_fonts$to[i])) {
      return(script_fonts$font[i])
    }
  }
  default_font
}

# A font that has every letter of the text: the one asked for, or else the matching Noto font
font_for <- function(text, family, bold = FALSE) {
  font <- find_font(family, bold)
  if (has_letters(font, text)) return(font)
  other <- noto_for(text)
  if (tolower(other) != tolower(family)) {
    substitute <- find_font(other, bold)
    if (has_letters(substitute, text)) {
      # Another script of the default family is no surprise
      if (tolower(family) != tolower(default_font)) {
        cli::cli_inform(c(
          "i" = "{.val {family}} does not have all the letters of {.val {text}}.",
          " " = "Using {.val {other}} instead."
        ))
      }
      return(substitute)
    }
  }
  cli::cli_abort(
    c(
      "{.val {family}} does not have all the letters of {.val {text}}.",
      "i" = "Choose a font made for that script with {.arg font}."
    ),
    class = c("bhoopatam_error_font", "bhoopatam_error"),
    call = NULL
  )
}

# When a font lacks a letter, the text library quietly takes it from some other font
has_letters <- function(font, text) {
  glyphs <- shape_line(text, font, 10)$shape
  all(glyphs$index != 0) && all(glyphs$font_path == font$path)
}
