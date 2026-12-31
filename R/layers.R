# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Add map layers to a poster
#'
#' Each function adds one layer to a poster created with [poster()]. Colours are set by the theme;
#' see [theme_poster()].
#'
#' OpenStreetMap classifies harbours and backwaters as inland water. Without `layer_water()`, they
#' appear as land. Where the sea meets inland water, the two colours are blended.
#'
#' If a map has no data for a layer, a message is displayed and the layer is left empty.
#'
#' @param roads `"driving"` for roads open to cars, or `"all"` to include lanes and footpaths.
#' @param width Relative width of the roads. The default is 1. Roads are also drawn thinner on maps
#'   that cover a larger area.
#' @param blend Logical. Should the sea and inland water be blended where they meet?
#' @param reach Width of the fade at each edge, as a proportion of the shorter side of the page.
#'   From 0 to 0.5.
#' @param strength Opacity of the fade at the edges, from 0 to 1. It is slightly higher in the
#'   corners.
#' @returns A layer to add to a poster with `+`.
#' @seealso [poster_title()] and [theme_poster()] for other parts of a poster.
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
