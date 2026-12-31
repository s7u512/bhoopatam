# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Create a poster
#'
#' Creates a complete poster of a place, with roads, a title, and a subtitle. The result can be
#' modified with `+`, in the same way as a poster created with [poster()].
#'
#' @param place A place name, coordinates, or both, as a single string: `"Mumbai, India"`,
#'   `"18.9277, 72.8342"`, or `"18.9277, 72.8342, Mumbai, India"`. The map extends 10 km from the
#'   centre. For other distances, supply a place created with [fetch_place()].
#' @inheritParams poster
#' @param sea,water,parks Logical. Should the sea, inland water, or parks be shown?
#' @param roads `"driving"` for roads open to cars, or `"all"` to include lanes and footpaths.
#' @param road_width Relative width of the roads. The default is 1.
#' @param title `"name"` for the English name of the place, `"local"` for its name in `language`,
#'   or any other text. `NULL` for no title.
#' @param language A language code, such as `"ml"` for Malayalam. If supplied, the title and
#'   subtitle default to `"local"`.
#' @param font,subtitle_font Names of the fonts. See [poster_title()].
#' @param subtitle `"country"` or `"name"` for the English name of the country or place, `"local"`
#'   for the name of the country in `language`, or any other text. `NULL` for no subtitle.
#' @param coordinates Logical. Should the coordinates be shown?
#' @param theme Name of a theme, or path to a JSON file. See [theme_poster()].
#' @param fade Logical. Should the map fade towards the edges?
#' @returns A poster object. Print it to display a preview, or use [save_poster()] to save it.
#' @inheritSection poster Attribution
#' @seealso [poster()] to build a poster from layers, [update_frame()] to adjust the view.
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
make_poster <- function(place, sea = FALSE, water = FALSE, parks = FALSE,
                        roads = c("driving", "all"),
                        road_width = 1, title = "name", language = NULL, font = "Noto Sans",
                        subtitle = "country", subtitle_font = "Noto Sans", coordinates = TRUE,
                        theme = "bhoopatam_dark", fade = TRUE, width = NULL, height = NULL,
                        units = c("cm", "mm", "in"), paper = NULL,
                        orientation = c("portrait", "landscape")) {
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  roads <- rlang::arg_match(roads)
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
  if (is.character(place)) place <- fetch_by_text(place)

  p <- poster(place, width, height, units, paper, orientation) + theme_poster(theme)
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
fetch_by_text <- function(text) {
  check_text(text, "place")
  do.call(fetch_place, place_parts(text))
}

place_parts <- function(text) {
  parts <- trimws(strsplit(text, ",", fixed = TRUE)[[1]])
  parts <- as.list(parts[nzchar(parts)])
  numbers <- suppressWarnings(as.numeric(unlist(parts[1:2])))
  if (length(parts) >= 2 && !anyNA(numbers)) parts[1:2] <- as.list(numbers)
  parts
}
