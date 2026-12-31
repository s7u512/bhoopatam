# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Find the right view
#'
#' `update_frame()` moves or zooms the last poster you saw, and shows it again. Each call goes on from
#' the view before it, so you can run the same line again to go further. When you like what you see,
#' keep it with `last_poster()`.
#'
#' The last poster you saw is the last one that was printed, or that `update_frame()` returned. Your
#' own variables are not changed: after `update_frame()`, a poster you called `p` still has its old
#' view, until you run `p <- last_poster()`.
#'
#' The new centre and reach are shown each time. Give them to [fetch_place()] to get the same view in
#' a script. To change a poster in a script, or its page or place, use [update_poster()].
#'
#' Only the parts of the map that are not there yet are downloaded, so small changes are quick, and
#' zooming in downloads nothing.
#'
#' @param ... A new centre, as a latitude and a longitude in degrees. You can paste them as a map
#'   website gives them, with or without quotes.
#' @param north,east How far to move the map, in metres. Negative numbers move it south and west.
#' @param zoom How much closer to look, compared with now. `2` is twice as close, and `0.5` shows
#'   twice as much.
#' @param distance How far the map reaches, in metres, instead of `zoom`.
#' @returns A poster.
#' @examplesIf interactive()
#' mumbai <- fetch_place("Mumbai", "India", sea = TRUE)
#' p <- make_poster(mumbai, sea = TRUE)
#' p
#' update_frame(north = -4000)
#' update_frame(north = -4000) # 8 km south by now
#' update_frame(zoom = 1.5)
#' p <- last_poster()
#' @export
update_frame <- function(..., north = 0, east = 0, zoom = NULL, distance = NULL) {
  given <- list(...)
  if (length(given) > 0 && inherits(given[[1]], "bhoopatam_poster")) {
    cli::cli_abort(
      c(
        "{.fn update_frame} works on the last poster you saw, so it does not take one.",
        "i" = "To move a certain poster, use {.code p <- update_poster(p, ...)}."
      ),
      call = NULL
    )
  }
  poster <- last_poster()
  poster$place <- move_place(
    poster$place, ..., north = north, east = east, zoom = zoom, distance = distance
  )
  place <- poster$place
  centre <- sprintf("%.4f, %.4f", place$lat, place$lon)
  cli::cli_inform("Centre: {centre}. Reach: {signif(place$distance / 1000, 3)} km.")
  # Noted here too, because a result that is given a name is not printed
  seen$last <- poster
  poster
}

seen <- new.env(parent = emptyenv()) # the last poster that was shown

#' @rdname update_frame
#' @export
last_poster <- function() {
  seen$last %||% cli::cli_abort(
    c(
      "No poster has been shown yet.",
      "i" = "Make one with {.fn make_poster}, and print it first."
    ),
    call = NULL
  )
}

# The same place with a new frame. Only the parts that are not there yet are downloaded.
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
