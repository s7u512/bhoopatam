# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Change the view, page, or place of a poster
#'
#' `update_poster()` returns a copy of a poster with a different view, page size, or place. The
#' design is not changed. To change the design, add parts with `+`.
#'
#' If `place` is supplied, titles and subtitles such as `"name"` and `"local"` are updated for the
#' new place. Custom text is not changed.
#'
#' @param poster A poster created with [poster()] or [make_poster()].
#' @param place A place created with [fetch_place()].
#' @inheritParams update_frame
#' @param width,height,paper Page size. By default, the page size is not changed. Supply `width`
#'   and `height`, or a `paper` size from `"A0"` to `"A6"`.
#' @inheritParams poster
#' @returns A poster object. `poster` is not modified.
#' @seealso [update_frame()] to adjust the view interactively.
#' @examplesIf interactive()
#' mumbai <- fetch_place("Mumbai", "India")
#' p <- make_poster(mumbai, sea = TRUE, theme = "teal_orange")
#' p <- update_poster(p, north = 2000, zoom = 1.3)
#' p <- update_poster(p, 18.9277, 72.8342)
#' large <- update_poster(p, paper = "A3")
#' kochi <- update_poster(p, place = fetch_place("Kochi", "India"))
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
