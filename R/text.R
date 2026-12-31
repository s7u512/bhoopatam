# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# The title and the lines under it.

#' Add a title and a subtitle to a poster
#'
#' `poster_title()` adds the large name. `poster_subtitle()` adds the smaller line under it, and the
#' place's coordinates.
#'
#' English titles are set in spaced capitals. Other scripts are left as they are, because capitals
#' and spaces would break them. Text that is too long for the page is made smaller.
#'
#' @section Fonts:
#' Give a font by its name, such as `"Gayathri"`. It is looked for on your computer first, and then
#' on [Google Fonts](https://fonts.google.com), from where it is downloaded and kept. If it cannot
#' be found, you get an error, never a different font. If you choose a font that does not have the
#' letters you need, the matching Noto font is used, and you are told.
#'
#' Text is drawn as shapes, so SVG and PDF files look right on computers without the font.
#'
#' @param title `"name"` for the place's English name, `"local"` for its name in the language you choose
#'   with `language`, or any text of your own.
#' @param subtitle `"country"` or `"name"` for their English names, `"local"` for the country's name in
#'   the language you choose, or any text of your own. `NULL` leaves it out.
#' @param language A language code, such as `"ml"` for Malayalam, `"hi"` for Hindi, or `"kn"` for
#'   Kannada. If you give only this, you get the local name. Wikipedia has a
#'   [list of codes](https://en.wikipedia.org/wiki/List_of_ISO_639_language_codes).
#' @param font The name of a font. Noto Sans has matching fonts for most scripts, and the right one is
#'   found for you.
#' @param size The size of the text in points. If you leave it out, it follows the size of the page.
#' @param caps `FALSE` to leave English text as you typed it, without spaced capitals.
#' @param coordinates `FALSE` to leave out the place's coordinates.
#' @returns A part to add to a poster with `+`.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India")
#' poster(kochi) + layer_roads() + poster_title() + poster_subtitle()
#' poster(kochi) + layer_roads() +
#'   poster_title(language = "ml", font = "Gayathri") +
#'   poster_subtitle(language = "ml")
#' @export
poster_title <- function(title = "name", language = NULL, font = "Noto Sans", size = NULL,
                         caps = TRUE) {
  if (missing(title) && !is.null(language)) title <- "local"
  check_text(title, "title")
  check_text(language, "language", optional = TRUE)
  check_text(font, "font")
  check_size(size)
  check_flag(caps, "caps")
  check_language(title, language)
  new_text("title", text = title, language = language, font = font, size = size, caps = caps)
}

#' @rdname poster_title
#' @export
poster_subtitle <- function(subtitle = "country", language = NULL, font = "Noto Sans", size = NULL,
                            caps = TRUE, coordinates = TRUE) {
  if (missing(subtitle) && !is.null(language)) subtitle <- "local"
  check_text(subtitle, "subtitle", optional = TRUE)
  check_text(language, "language", optional = TRUE)
  check_text(font, "font")
  check_size(size)
  check_flag(caps, "caps")
  check_flag(coordinates, "coordinates")
  check_language(subtitle, language)
  new_text(
    "subtitle",
    text = subtitle, language = language, font = font, size = size, caps = caps,
    coordinates = coordinates
  )
}

check_language <- function(text, language) {
  if (!identical(text, "local") || !is.null(language)) return(invisible())
  cli::cli_abort(
    c(
      "{.code \"local\"} needs a {.arg language}, such as {.val ml} for Malayalam.",
      "i" = "OpenStreetMap's main name for a place is often the English one."
    ),
    call = NULL
  )
}

check_size <- function(size) {
  if (is.null(size) || (is_number(size) && size > 0)) return(invisible())
  cli::cli_abort("{.arg size} must be a number of points above 0, such as 40.", call = NULL)
}

new_text <- function(kind, ...) {
  structure(list(kind = kind, ...), class = c("bhoopatam_text", "bhoopatam_part"))
}

# The words and the font are settled as soon as the text is added, so mistakes show up right away
#' @export
add_part.bhoopatam_text <- function(part, poster) {
  words <- if (!is.null(part$text)) text_words(part, poster$place)
  if (!is.null(words)) {
    part$latin <- is_latin(words)
    part$words <- if (part$latin && part$caps) toupper(words) else words
    part$face <- font_for(part$words, part$font, bold = part$kind == "title")
  }
  poster[[part$kind]] <- part
  poster
}

text_words <- function(part, place) {
  switch(part$text,
    name = place$name,
    local = if (part$kind == "title") {
      local_name(place, part$language)
    } else {
      local_country(place, part$language)
    },
    country = if (part$kind == "subtitle") country_name(place) else part$text,
    part$text
  )
}

local_name <- function(place, language) {
  if (language %in% names(place$local_names)) return(place$local_names[[language]])
  # Many places have no separate name in the language of their country, because the main one is in it
  only <- country_data()$only_language[country_code(place)]
  if (identical(unname(only), language) && !is.null(place$main_name)) return(place$main_name)
  known <- names(place$local_names)
  cli::cli_abort(
    c(
      "OpenStreetMap has no name for {place$name} in the language {.val {language}}.",
      "i" = if (length(known) > 0) "It has names in: {known}.",
      "i" = "You can also type the name yourself: {.code poster_title(\"...\")}."
    ),
    class = c("bhoopatam_error_no_name", "bhoopatam_error"),
    call = NULL
  )
}

country_name <- function(place) {
  if (!is.na(place$country)) return(place$country)
  cli::cli_abort(
    c(
      "The country of {place$name} is not known.",
      "i" = "Type it yourself: {.code poster_subtitle(\"...\")}, or use {.code NULL} for none."
    ),
    call = NULL
  )
}

# From Unicode: the names of countries in many languages, and the language of those with only one
country_data <- function() {
  readRDS(system.file("countries.rds", package = "bhoopatam", mustWork = TRUE))
}

# The country of a place typed by hand is only known by its name
country_code <- function(place) {
  if (!is.null(place$country_code) && !is.na(place$country_code)) return(place$country_code)
  english <- country_data()$names$en
  names(english)[match(tolower(place$country), tolower(english))]
}

local_country <- function(place, language) {
  english <- country_name(place)
  names <- country_data()$names
  code <- country_code(place)
  found <- if (language %in% names(names) && !is.na(code)) names[[language]][code]
  if (!is.null(found) && !is.na(found)) return(unname(found))
  cli::cli_abort(
    c(
      "There is no name for {english} in the language {.val {language}}.",
      "i" = "Use {.code \"country\"} for the English name, or type it yourself."
    ),
    class = c("bhoopatam_error_no_name", "bhoopatam_error"),
    call = NULL
  )
}

# Mostly Latin letters? Text without any letters, such as "2026", counts as Latin.
is_latin <- function(text) {
  letters <- utf8ToInt(gsub("[^[:alpha:]]", "", text))
  latin <- letters < 0x250 | (letters >= 0x1E00 & letters <= 0x1EFF)
  length(letters) == 0 || mean(latin) > 0.8
}

# Shaping ------------------------------------------------------------------------------------

# Puts the right letter shapes in the right places, for any script
shape_line <- function(text, font, size, tracking = 0) {
  textshaping::shape_text(
    text, path = font$path, index = font$index, size = size, res = 72, tracking = tracking
  )
}

# The outlines of a line of text, in points. x starts at 0, and y is 0 on the baseline.
text_outline <- function(text, font, size, tracking = 0) {
  line <- shape_line(text, font, size, tracking)
  glyphs <- line$shape
  parts <- lapply(seq_len(nrow(glyphs)), function(i) {
    outline <- systemfonts::glyph_outline(
      glyphs$index[i], path = glyphs$font_path[i], index = glyphs$font_index[i],
      size = size, tolerance = 0.02
    )
    if (nrow(outline) == 0) return(NULL) # a space
    data.frame(
      x = outline$x + glyphs$x_offset[i], y = outline$y + glyphs$y_offset[i],
      glyph = i, contour = paste(i, outline$contour)
    )
  })
  all <- do.call(rbind, parts)
  if (is.null(all)) return(NULL)
  all$x <- all$x - min(all$x)
  all$y <- all$y - line$metrics$pen_y
  all$contour <- match(all$contour, unique(all$contour))
  all
}

# Drawing ------------------------------------------------------------------------------------

cm_per_point <- 2.54 / 72

# Draws an outline with its baseline at height y, in cm from the bottom left of the page. `at` says
# which part of the text x is: 0 for its left end, 0.5 for its middle, 1 for its right end.
draw_outline <- function(outline, x, y, colour, alpha = 1, at = 0.5, halo = NULL) {
  left <- x - at * max(outline$x) * cm_per_point
  draw <- function(gp) {
    grid::grid.path(
      left + outline$x * cm_per_point, y + outline$y * cm_per_point,
      default.units = "cm", id = outline$contour, pathId = outline$glyph,
      rule = "winding", gp = gp
    )
  }
  # A faint glow in the colour of the paper, so the map does not run into the letters
  if (!is.null(halo)) {
    # Its width follows the height of the letters, so it looks the same around small and large text
    mm <- glow_width * max(outline$y) * cm_per_point * 10
    glow <- function(times, alpha) {
      draw(grid::gpar(
        fill = halo$colour, col = halo$colour, lwd = times * mm / 25.4 * 96, linejoin = "round",
        alpha = alpha
      ))
    }
    for (times in seq(3.5, 1.5, by = -0.5)) glow(times, 0.06)
    glow(1, 0.35)
  }
  draw(grid::gpar(fill = colour, col = NA, alpha = alpha))
}

# On a page whose shorter side is 30 cm: heights in cm, sizes in points
text_layout <- list(
  line = 3.75, line_width = 6, above_line = 0.33, below_line = 0.34, between = 0.45,
  title_latin = 40, title_other = 56, title_tracking = 450, subtitle = 22, coordinates = 14
)

fit_width <- 0.84 # of the page's width
glow_width <- 0.08 # of the letters' height
small_text_strength <- 0.85 # for the coordinates and the credit

# The outline of some text, made smaller if it is wider than the page allows
fitted_outline <- function(text, font, size, poster, tracking = 0) {
  outline <- text_outline(text, font, size, tracking)
  if (is.null(outline)) return(NULL)
  shrink <- min(1, fit_width * poster$width / (max(outline$x) * cm_per_point))
  outline$x <- outline$x * shrink
  outline$y <- outline$y * shrink
  outline
}

# The lines are placed by the letters' real height and depth, so tall and hanging letters never
# touch their neighbours, whatever the script
draw_texts <- function(poster) {
  scale <- short_side(poster) / 30
  layout <- text_layout
  middle <- poster$width / 2
  ink <- poster$theme$text
  halo <- text_halo(poster)
  line <- layout$line * scale

  title <- poster$title
  subtitle <- poster$subtitle
  if (!is.null(title)) {
    size <- title$size %||% ((if (title$latin) layout$title_latin else layout$title_other) * scale)
    tracking <- if (title$latin && title$caps) layout$title_tracking else 0
    outline <- fitted_outline(title$words, title$face, size, poster, tracking)
    if (!is.null(outline)) {
      depth <- max(0, -min(outline$y)) * cm_per_point
      draw_outline(outline, middle, line + layout$above_line * scale + depth, ink, halo = halo)
    }
  }
  if (!is.null(title) && !is.null(subtitle)) {
    half <- layout$line_width * scale / 2
    grid::grid.lines(
      middle + c(-half, half), line, default.units = "cm",
      gp = grid::gpar(col = ink, lwd = scale)
    )
  }

  top <- line - layout$below_line * scale
  below <- function(outline, alpha = 1) {
    y <- top - max(outline$y) * cm_per_point
    draw_outline(outline, middle, y, ink, alpha, halo = halo)
    top <<- y - max(0, -min(outline$y)) * cm_per_point - layout$between * scale
  }
  if (!is.null(subtitle$words)) {
    size <- subtitle$size %||% (layout$subtitle * scale)
    outline <- fitted_outline(subtitle$words, subtitle$face, size, poster)
    if (!is.null(outline)) below(outline)
  }
  if (isTRUE(subtitle$coordinates)) {
    where <- sub(", ", " / ", format_position(poster$place$lat, poster$place$lon))
    below(text_outline(where, small_text_font(), layout$coordinates * scale), alpha = small_text_strength)
  }
}

# The map runs behind the text, so it needs a glow to stand out
text_halo <- function(poster) {
  list(colour = poster$theme$bg)
}

# The credit and the coordinates must never stop a poster, so they make do with what is there
small_text_font <- function() {
  pick_style(installed_fonts(), default_font, bold = FALSE) %||% {
    font <- systemfonts::match_fonts("sans")
    list(path = font$path, index = font$index, family = "sans")
  }
}

# The credit is always readable, even if a theme's text colour is not
readable_ink <- function(theme) {
  if (contrast(theme$text, theme$bg) >= 3) return(theme$text)
  if (contrast("#000000", theme$bg) > contrast("#FFFFFF", theme$bg)) "#000000" else "#FFFFFF"
}

# The contrast ratio of two colours, from 1 to 21, as the web's accessibility rules define it
contrast <- function(a, b) {
  brightness <- function(colour) {
    x <- grDevices::col2rgb(colour)[, 1] / 255
    x <- ifelse(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055)^2.4)
    sum(x * c(0.2126, 0.7152, 0.0722))
  }
  both <- sort(c(brightness(a), brightness(b)))
  (both[2] + 0.05) / (both[1] + 0.05)
}
