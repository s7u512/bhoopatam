# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Make a poster in one go
#'
#' `make_poster()` is a shortcut for [poster()] with the usual parts added: roads, the fade, a title,
#' and a subtitle. It returns the same kind of poster, so you can still add to it with `+`.
#'
#' @inheritParams poster
#' @param sea,water,parks `TRUE` to show the sea, inland water, or parks.
#' @param roads `"driving"` or `"all"`. If you leave it out, every road that was fetched is drawn.
#' @param road_width How thick the roads are. `1` is the usual width.
#' @param title,font The title, as in [poster_title()]. `NULL` leaves it out.
#' @param language A language code, for a title or subtitle that is `"local"`.
#' @param subtitle,subtitle_font,coordinates The lines under it, as in [poster_subtitle()].
#' @param theme A theme's name or the path of a JSON file, as in [theme_poster()].
#' @param fade `FALSE` to leave out the fade around the edges.
#' @returns A poster. Save it with [save_poster()].
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India", sea = TRUE, water = TRUE)
#' make_poster(kochi, sea = TRUE, water = TRUE)
#' make_poster(kochi,
#'   sea = TRUE, water = TRUE, title = "local", subtitle = "local", language = "ml",
#'   font = "Gayathri", theme = "laterite", paper = "A3"
#' )
#' @export
make_poster <- function(place, sea = FALSE, water = FALSE, parks = FALSE, roads = NULL,
                        road_width = 1, title = "name", language = NULL, font = "Noto Sans",
                        subtitle = "country", subtitle_font = "Noto Sans", coordinates = TRUE,
                        theme = "bhoopatam_light", fade = TRUE, width = NULL, height = NULL,
                        units = c("cm", "mm", "in"), paper = NULL,
                        orientation = c("portrait", "landscape"), download = FALSE) {
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  check_flag(sea, "sea")
  check_flag(water, "water")
  check_flag(parks, "parks")
  check_flag(fade, "fade")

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
