# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Move a poster, or change its page or its place
#'
#' `update_poster()` keeps the design of a poster, and changes what it shows and on what page. To
#' change the design itself, add parts with `+`: a new theme, title, or layer replaces the old one.
#'
#' To find the right view by trying, [update_frame()] is quicker.
#'
#' With `place`, the same design is used for another place. A title such as `"name"` or `"local"`
#' follows the new place, and a title you typed yourself stays. The new place gets the
#' same layers.
#'
#' @param poster A poster from [poster()] or [make_poster()].
#' @param place Another place, from [fetch_place()].
#' @inheritParams update_frame
#' @param width,height,paper A new size for the page. Give `width` and `height`, or a `paper` size from
#'   `"A0"` to `"A6"`. If you leave them out, the page stays as it is.
#' @inheritParams poster
#' @returns A poster. The original is not changed, so give the result a name to keep it.
#' @examplesIf interactive()
#' mumbai <- fetch_place("Mumbai", "India", sea = TRUE)
#' p <- make_poster(mumbai, sea = TRUE, theme = "teal_orange")
#' p <- update_poster(p, north = 2000, zoom = 1.3)
#' p <- update_poster(p, 18.9277, 72.8342)
#' large <- update_poster(p, paper = "A3")
#' kochi <- update_poster(p, place = fetch_place("Kochi", "India", sea = TRUE))
#' @export
update_poster <- function(poster, ..., north = 0, east = 0, zoom = NULL, distance = NULL,
                          place = NULL, width = NULL, height = NULL, units = c("cm", "mm", "in"),
                          paper = NULL, orientation = c("portrait", "landscape")) {
  check_poster(poster)
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  if (!is.null(paper) || !is.null(width) || !is.null(height)) {
    size <- page_size(width, height, units, paper, orientation)
    poster$width <- size[[1]]
    poster$height <- size[[2]]
    poster$size_chosen <- TRUE
  }
  if (!is.null(place)) {
    check_place(place)
    poster$place <- place
    # Adding each part again makes it look at the new place
    for (part in c(poster$layers, list(poster$title), list(poster$subtitle))) {
      if (!is.null(part)) poster <- poster + part
    }
  }
  poster$place <- move_place(
    poster$place, ..., north = north, east = east, zoom = zoom, distance = distance
  )
  poster
}

check_poster <- function(poster) {
  if (inherits(poster, "bhoopatam_poster")) return(invisible())
  cli::cli_abort(
    c("{.arg poster} must be a poster.", "i" = "Make one with {.fn poster}."),
    call = NULL
  )
}
