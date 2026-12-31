# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Adjust the view of a poster
#'
#' `update_frame()` moves or zooms the last poster displayed. Repeated calls are cumulative.
#' `last_poster()` returns the last poster displayed. `poster_frame()` moves or zooms a poster when
#' added with `+`.
#'
#' `update_frame()` is intended for interactive use. It does not modify posters assigned to
#' variables. To keep the result, assign it with `p <- last_poster()`. In scripts, use
#' `poster_frame()` or [update_poster()].
#'
#' The last poster displayed is the last one printed or returned by `update_frame()`.
#'
#' `update_frame()` displays the new centre and distance, which can be supplied to [fetch_place()]
#' to reproduce the view.
#'
#' Only map data that is not cached is downloaded.
#'
#' @param ... New centre, as a latitude and longitude in degrees, or as a single string.
#' @param north,east Distance to move the map, in metres. Negative values move it south or west.
#' @param zoom Zoom factor relative to the current view. 2 halves the distance shown, and 0.5
#'   doubles it.
#' @param distance Distance from the centre to the farther edges of the page, in metres. From 500
#'   to 25,000. Used instead of `zoom`.
#' @returns `update_frame()` and `last_poster()` return a poster object. `poster_frame()` returns a
#'   part to add to a poster with `+`.
#' @seealso [update_poster()] to change the page or place.
#' @examplesIf interactive()
#' mumbai <- fetch_place("Mumbai", "India")
#' p <- make_poster(mumbai, sea = TRUE)
#' p
#' update_frame(north = -4000)
#' update_frame(north = -4000) # 8 km south in total
#' update_frame(zoom = 1.5)
#' p <- last_poster()
#'
#' p + theme_poster("blueprint") + poster_frame(east = 500)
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

#' @rdname update_frame
#' @export
poster_frame <- function(..., north = 0, east = 0, zoom = NULL, distance = NULL) {
  structure(
    list(
      kind = "frame",
      change = list(..., north = north, east = east, zoom = zoom, distance = distance)
    ),
    class = c("bhoopatam_frame", "bhoopatam_part")
  )
}

#' @export
add_part.bhoopatam_frame <- function(part, poster) {
  poster$place <- do.call(move_place, c(list(poster$place), part$change))
  poster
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
  fetch_layers(details, frame$distance)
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

abort_zoom <- function(now, zoom) {
  # Rounded inwards, so that the numbers shown always work
  least <- ceiling(100 * now / widest) / 100
  most <- floor(100 * now / closest) / 100
  hint <- if (zoom < 1 && least >= 1) {
    "This map is already as wide as it can be ({widest / 1000} km)."
  } else if (zoom > 1 && most <= 1) {
    "This map is already as close as it can be ({closest / 1000} km)."
  } else {
    "From here, {.arg zoom} can be from {least} to {most}."
  }
  cli::cli_abort(
    c(
      "A {.arg zoom} of {zoom} would show {signif(now / zoom / 1000, 3)} km from the centre.",
      "i" = hint
    ),
    call = NULL
  )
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
    cli::cli_abort(
      c(
        "{.arg zoom} must be a number above 0.",
        "i" = "Use {.code zoom = 2} to look closer, or {.code zoom = 0.5} to see more."
      ),
      call = NULL
    )
  }
  new <- now / zoom
  if (new < closest || new > widest) abort_zoom(now, zoom)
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
