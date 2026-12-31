# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Add the map to a poster
#'
#' Each function adds one layer to a [poster()]. Colours come from the poster's theme.
#'
#' Where the sea meets inland water, such as at a harbour mouth, one colour fades into the other.
#' OpenStreetMap counts harbours and backwaters as inland water, so without `layer_water()` they
#' look like land.
#'
#' A place comes with all its layers, so you can add any of them. Only if its map is no longer kept,
#' such as after [cache_clear()], are you asked whether to download it again. In a script, it stops and
#' shows what to change.
#'
#' @param roads `"driving"` or `"all"`. If you leave it out, every road that was fetched is drawn.
#' @param width How thick the roads are. `2` is twice as thick as usual, and `0.5` is half. Lines
#'   already get thinner on maps that cover a larger area, and thicker on close-up ones.
#' @param blend `FALSE` for a hard edge where the sea meets inland water.
#' @param reach How far the fade comes in from every edge, as a share of the page's shorter side.
#' @param strength How strong the fade is at the edges, from 0 to 1. The corners are a little
#'   stronger.
#' @returns A layer to add to a poster with `+`.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India", sea = TRUE, water = TRUE)
#' poster(kochi) + layer_sea() + layer_water() + layer_roads(width = 1.5)
#' @name layers
NULL

#' @rdname layers
#' @export
layer_roads <- function(roads = NULL, width = 1) {
  if (!is.null(roads)) roads <- rlang::arg_match0(roads, c("driving", "all"))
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
  if (part$kind != "fade") {
    poster$place <- with_layer(poster$place, part, poster$download)
  }
  poster$layers[[part$kind]] <- part
  poster
}

# The place with the layer's data in it, downloaded now if that is allowed
with_layer <- function(place, layer, download) {
  has_it <- layer$kind %in% names(place$layers)
  if (layer$kind == "roads" && identical(layer$roads, "all")) has_it <- place$road_type == "all"
  if (has_it) return(place)

  needed <- if (layer$kind == "roads") "roads_all" else layer$kind
  # Every tile holds all the layers, so there is often nothing to download
  is_kept <- all(file.exists(tile_path(tiles_for(place$lat, place$lon, place$distance))))
  if (!is_kept && !download && !agrees_to_download(needed, place)) abort_missing(needed, place)
  wanted <- union(layer_keys(place), needed)
  if (needed == "roads_all") wanted <- setdiff(wanted, "roads_driving")
  fetch_layers(place_details(place), place$distance, wanted)
}

agrees_to_download <- function(layer, place) {
  if (!rlang::is_interactive()) return(FALSE)
  question <- cli::format_inline(
    "The {layer_labels[[layer]]} for {place$name} {?is/are} not downloaded yet. Download now?",
    .envir = environment()
  )
  isTRUE(utils::askYesNo(question))
}

abort_missing <- function(layer, place) {
  argument <- if (layer == "roads_all") "roads = \"all\"" else paste(layer, "= TRUE")
  cli::cli_abort(
    c(
      "{place$name}'s map does not have the {layer_labels[[layer]]} yet.",
      "i" = "Add {.code {argument}} to {.fn fetch_place}, or",
      "i" = "use {.code poster(..., download = TRUE)}."
    ),
    class = c("bhoopatam_error_missing_layer", "bhoopatam_error"),
    call = NULL
  )
}
