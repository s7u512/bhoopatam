# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Make a poster in one go
#'
#' `make_poster()` is a shortcut for [poster()] with the usual parts added: roads, the fade, a title,
#' and a subtitle. It returns the same kind of poster, so you can still add to it with `+`.
#'
#' @param place What to make a poster of: a place's name, such as `"Mumbai, India"`; coordinates, such as
#'   `"18.9277, 72.8342"`; or both, such as `"18.9277, 72.8342, Mumbai, India"`. All in one text. The map
#'   is downloaded if you do not have it, and reaches 10 km from the centre. For anything else, such as
#'   another distance, get the place with [fetch_place()] first and give that instead.
#' @inheritParams poster
#' @param sea,water,parks `TRUE` to show the sea, inland water, or parks.
#' @param roads `"driving"` or `"all"`. If you leave it out, every road that was fetched is drawn.
#' @param road_width How thick the roads are. `1` is the usual width.
#' @param title The title: `"name"` for the place's English name, `"local"` for its name in `language`, or
#'   any text of your own. `NULL` leaves it out.
#' @param font,subtitle_font The names of the fonts, as in [poster_title()].
#' @param language A language code, such as `"ml"` for Malayalam. The title and the subtitle are then in
#'   that language, unless you give your own.
#' @param subtitle The line under the title: `"country"` or `"name"` for their English names, `"local"`
#'   for the country's name in `language`, or any text of your own. `NULL` leaves it out.
#' @param coordinates `FALSE` to leave out the place's coordinates.
#' @param theme A theme's name or the path of a JSON file, as in [theme_poster()].
#' @param fade `FALSE` to leave out the fade around the edges.
#' @returns A poster. Save it with [save_poster()].
#' @examplesIf interactive()
#' make_poster("Kochi, India", sea = TRUE, water = TRUE)
#' make_poster("Kochi, India", sea = TRUE, water = TRUE, language = "ml")
#'
#' kochi <- fetch_place("Kochi", "India", distance = 5000)
#' make_poster(kochi,
#'   sea = TRUE, water = TRUE, language = "ml",
#'   font = "Gayathri", theme = "laterite", paper = "A3"
#' )
#' @export
make_poster <- function(place, sea = FALSE, water = FALSE, parks = FALSE, roads = NULL,
                        road_width = 1, title = "name", language = NULL, font = "Noto Sans",
                        subtitle = "country", subtitle_font = "Noto Sans", coordinates = TRUE,
                        theme = "bhoopatam_dark", fade = TRUE, width = NULL, height = NULL,
                        units = c("cm", "mm", "in"), paper = NULL,
                        orientation = c("portrait", "landscape"), download = FALSE) {
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  if (is.character(place) && is.character(sea)) {
    cli::cli_abort(
      c(
        "Give the place as one text.",
        "i" = "Such as {.code make_poster(\"Mumbai, India\")}."
      ),
      call = NULL
    )
  }
  check_flag(sea, "sea")
  check_flag(water, "water")
  check_flag(parks, "parks")
  check_flag(fade, "fade")
  # A language on its own is for everything that was not given
  if (!is.null(language)) {
    if (missing(title)) title <- "local"
    if (missing(subtitle)) subtitle <- "local"
  }
  if (is.character(place)) {
    place <- fetch_by_text(place, roads = roads %||% "driving", sea = sea, water = water, parks = parks)
  }

  p <- poster(place, width, height, units, paper, orientation, download) + theme_poster(theme)
  if (parks) p <- p + layer_parks()
  if (water) p <- p + layer_water()
  if (sea) p <- p + layer_sea()
  p <- p + layer_roads(roads, width = road_width)
  if (fade) p <- p + layer_fade()
  if (!is.null(title)) p <- p + poster_title(title, language = language, font = font)
  if (!is.null(subtitle) || coordinates) {
    p <- p + poster_subtitle(
      subtitle, language = language, font = subtitle_font, coordinates = coordinates
    )
  }
  p
}

# "Mumbai, India", "18.9277, 72.8342", or "18.9277, 72.8342, Mumbai, India"
fetch_by_text <- function(text, ...) {
  check_text(text, "place")
  do.call(fetch_place, c(place_parts(text), list(...)))
}

place_parts <- function(text) {
  parts <- trimws(strsplit(text, ",", fixed = TRUE)[[1]])
  parts <- as.list(parts[nzchar(parts)])
  numbers <- suppressWarnings(as.numeric(unlist(parts[1:2])))
  if (length(parts) >= 2 && !anyNA(numbers)) parts[1:2] <- as.list(numbers)
  parts
}
