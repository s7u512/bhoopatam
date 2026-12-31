# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Add the map to a poster
#'
#' Each function adds one layer to a [poster()]. Colours come from the poster's theme.
#'
#' Where the sea meets inland water, such as at a harbour mouth, one colour fades into the other.
#' OpenStreetMap counts harbours and backwaters as inland water, so without `layer_water()` they
#' look like land.
#'
#' @param roads `"driving"` for roads that cars use, or `"all"` to add lanes and footpaths.
#' @param width How thick the roads are. `2` is twice as thick as usual, and `0.5` is half. Lines
#'   already get thinner on maps that cover a larger area, and thicker on close-up ones.
#' @param blend `FALSE` for a hard edge where the sea meets inland water.
#' @param reach How far the fade comes in from every edge, as a share of the page's shorter side.
#' @param strength How strong the fade is at the edges, from 0 to 1. The corners are a little
#'   stronger.
#' @returns A layer to add to a poster with `+`.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India")
#' poster(kochi) + layer_sea() + layer_water() + layer_roads(width = 1.5)
#' @name layers
NULL

#' @rdname layers
#' @export
layer_roads <- function(roads = c("driving", "all"), width = 1) {
  roads <- rlang::arg_match(roads)
  if (!is_number(width) || width <= 0) {
    cli::cli_abort(
      "{.arg width} must be a number above 0. {.val {1}} is the usual width.",
      call = NULL
    )
  }
  new_layer("roads", roads = roads, width = width)
}

#' @rdname layers
#' @export
layer_sea <- function(blend = TRUE) {
  check_flag(blend, "blend")
  new_layer("sea", blend = blend)
}

#' @rdname layers
#' @export
layer_water <- function() new_layer("water")

#' @rdname layers
#' @export
layer_parks <- function() new_layer("parks")

#' @rdname layers
#' @export
layer_fade <- function(reach = 0.25, strength = 0.7) {
  is_share <- function(x, most) is_number(x) && x >= 0 && x <= most
  if (!is_share(reach, 0.5) || !is_share(strength, 1)) {
    cli::cli_abort(
      "{.arg reach} must be between 0 and 0.5, and {.arg strength} between 0 and 1.",
      call = NULL
    )
  }
  new_layer("fade", reach = reach, strength = strength)
}

new_layer <- function(kind, ...) {
  structure(list(kind = kind, ...), class = c("bhoopatam_layer", "bhoopatam_part"))
}

#' @export
print.bhoopatam_part <- function(x, ...) {
  cat("Part of a poster:", x$kind, "\n")
  cat("Add it with +, as in poster(place) + ...\n")
  invisible(x)
}

#' @export
add_part.bhoopatam_layer <- function(part, poster) {
  if (part$kind != "fade" && is.null(poster$place$layers[[part$kind]])) {
    cli::cli_inform("This map has no {layer_labels[[part$kind]]}.")
  }
  poster$layers[[part$kind]] <- part
  poster
}
