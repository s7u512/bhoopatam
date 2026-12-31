# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Move or zoom a map
#'
#' `move_place()` changes the centre of a map and how close it is, in any combination. The new map
#' has the same name and the same layers. Only the parts that are not there yet are downloaded, so
#' small changes are quick, and zooming in downloads nothing.
#'
#' To move a poster that you have already made, use [update_poster()].
#'
#' @param place A place from [fetch_place()].
#' @param ... A new centre, as a latitude and a longitude in degrees. You can paste them as a map
#'   website gives them, with or without quotes.
#' @param north,east How far to move the map, in metres. Negative numbers move it south and west.
#' @param zoom How much closer to look, compared with now. `2` is twice as close, and `0.5` shows
#'   twice as much.
#' @param distance How far the map reaches, in metres, instead of `zoom`.
#' @returns A place. The original is not changed.
#' @examplesIf interactive()
#' mumbai <- fetch_place("Mumbai", "India", sea = TRUE)
#' move_place(mumbai, 18.9277, 72.8342)
#' move_place(mumbai, north = 2000, east = -500)
#' move_place(mumbai, "18.9277, 72.8342", zoom = 1.5)
#' @export
move_place <- function(place, ..., north = 0, east = 0, zoom = NULL, distance = NULL) {
  check_place(place)
  frame <- new_frame(place, list(...), north, east, zoom, distance)
  if (identical(frame, place[names(frame)])) return(place)
  details <- place_details(place)
  details$lat <- frame$lat
  details$lon <- frame$lon
  warn_if_far(details, frame$lat, frame$lon)
  fetch_layers(details, frame$distance, layer_keys(place))
}

check_place <- function(place) {
  if (inherits(place, "bhoopatam_place")) return(invisible())
  cli::cli_abort(
    c(
      "{.arg place} must be a downloaded place, and not its name.",
      "i" = "Get one with {.fn fetch_place}."
    ),
    call = NULL
  )
}

# The new centre and distance
new_frame <- function(place, given, north, east, zoom, distance) {
  centre <- read_centre(given) %||% c(place$lat, place$lon)
  if (!is_number(north) || !is_number(east)) {
    cli::cli_abort("{.arg north} and {.arg east} must be numbers of metres.", call = NULL)
  }
  if (north != 0 || east != 0) {
    moved <- sf::st_sfc(sf::st_point(c(east, north)), crs = place_crs(centre[1], centre[2]))
    centre <- rev(as.vector(sf::st_coordinates(sf::st_transform(moved, 4326))))
  }
  check_centre(centre[1], centre[2])
  list(lat = centre[1], lon = centre[2], distance = new_distance(place$distance, zoom, distance))
}

new_distance <- function(now, zoom, distance) {
  if (!is.null(zoom) && !is.null(distance)) {
    cli::cli_abort("Give {.arg zoom} or {.arg distance}, not both.", call = NULL)
  }
  if (!is.null(distance)) {
    check_distance(distance)
    return(distance)
  }
  if (is.null(zoom)) return(now)
  if (!is_number(zoom) || zoom <= 0) {
    cli::cli_abort("{.arg zoom} must be a number above 0. {.val {2}} is twice as close.", call = NULL)
  }
  new <- now / zoom
  if (new < 500 || new > 20000) {
    cli::cli_abort(
      c(
        "A {.arg zoom} of {zoom} would show {signif(new / 1000, 3)} km from the centre.",
        "x" = "A map can show from 0.5 to 20 km.",
        "i" = "This one shows {now / 1000} km now."
      ),
      call = NULL
    )
  }
  new
}

# Two numbers, or one text with both, such as "18.9277, 72.8342". NULL if nothing is given.
read_centre <- function(given) {
  if (length(names(given)) > 0 && any(names(given) != "")) {
    unknown <- setdiff(names(given), "")
    cli::cli_abort("There is no argument called {.arg {unknown}}.", call = NULL)
  }
  if (length(given) == 0) return(NULL)
  if (length(given) == 1 && is.character(given[[1]])) {
    numbers <- strsplit(trimws(given[[1]]), "[ ,]+")[[1]]
    given <- as.list(suppressWarnings(as.numeric(numbers)))
  }
  if (length(given) != 2 || !all(vapply(given, is_number, NA))) {
    cli::cli_abort(
      c(
        "Could not make out the new centre.",
        "i" = "Give a latitude and a longitude, such as {.code 18.9277, 72.8342}.",
        "i" = "Or move the map with {.arg north} and {.arg east}, in metres."
      ),
      call = NULL
    )
  }
  c(given[[1]], given[[2]])
}
