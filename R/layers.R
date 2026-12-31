# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Add the map to a poster
#'
#' Each function adds one layer to a [poster()]. Colours come from the poster's theme.
#'
#' Where the sea meets inland water, such as at a harbour mouth, one colour fades into the other.
#' OpenStreetMap counts harbours and backwaters as inland water, so without `layer_water()` they
#' look like land.
#'
#' If the city does not have a layer yet, you are asked whether to download it. In a script, it
#' stops and shows what to change.
#'
#' @param roads `"driving"` or `"all"`. If you leave it out, every road that was fetched is drawn.
#' @param width How thick the roads are. `2` is twice as thick as usual, and `0.5` is half. Lines
#'   already get thinner on maps that cover a larger area, and thicker on close-up ones.
#' @param blend `FALSE` for a hard edge where the sea meets inland water.
#' @param top,bottom How far the fade reaches, as a share of the page's shorter side. `0` turns that
#'   end off.
#' @param strength How strong the fade is at the edge of the page, from 0 to 1.
#' @returns A layer to add to a poster with `+`.
#' @examplesIf interactive()
#' kochi <- fetch_city("Kochi", "India", sea = TRUE, water = TRUE)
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
layer_fade <- function(top = 0.12, bottom = 0.22, strength = 0.9) {
  is_share <- function(x) is_number(x) && x >= 0 && x <= 1
  if (!is_share(top) || !is_share(bottom) || !is_share(strength)) {
    cli::cli_abort(
      "{.arg top}, {.arg bottom}, and {.arg strength} must be between 0 and 1.",
      call = NULL
    )
  }
  new_layer("fade", top = top, bottom = bottom, strength = strength)
}

new_layer <- function(kind, ...) {
  structure(list(kind = kind, ...), class = c("bhoopatam_layer", "bhoopatam_part"))
}

#' @export
print.bhoopatam_layer <- function(x, ...) {
  cat("A layer of a poster:", x$kind, "\n")
  cat("Add it with +, as in poster(city) +", sprintf("layer_%s()\n", x$kind))
  invisible(x)
}

#' @export
add_part.bhoopatam_layer <- function(part, poster) {
  if (part$kind != "fade") {
    poster$city <- with_layer(poster$city, part, poster$download)
  }
  poster$layers[[part$kind]] <- part
  poster
}

# The city with the layer's data in it, downloaded now if that is allowed
with_layer <- function(city, layer, download) {
  has_it <- layer$kind %in% names(city$layers)
  if (layer$kind == "roads" && identical(layer$roads, "all")) has_it <- city$road_type == "all"
  if (has_it) return(city)

  needed <- if (layer$kind == "roads") "roads_all" else layer$kind
  if (!download && !agrees_to_download(needed, city)) abort_missing(needed, city)
  now <- names(city$layers)
  now[now == "roads"] <- paste0("roads_", city$road_type)
  if (needed == "roads_all") now <- setdiff(now, "roads_driving")
  place <- city[c("name", "country", "local_names", "address", "lat", "lon")]
  names(place) <- c("name", "country", "local_names", "address", "lat", "lon")
  fetch_layers(place, city$distance, c(now, needed))
}

agrees_to_download <- function(layer, city) {
  if (!rlang::is_interactive()) return(FALSE)
  question <- cli::format_inline(
    "The {layer_labels[[layer]]} for {city$name} {?is/are} not downloaded yet. Download now?",
    .envir = environment()
  )
  isTRUE(utils::askYesNo(question))
}

abort_missing <- function(layer, city) {
  argument <- if (layer == "roads_all") "roads = \"all\"" else paste(layer, "= TRUE")
  cli::cli_abort(
    c(
      "{city$name}'s map does not have the {layer_labels[[layer]]} yet.",
      "i" = "Add {.code {argument}} to {.fn fetch_city}, or",
      "i" = "use {.code poster(..., download = TRUE)}."
    ),
    class = c("bhoopatam_error_missing_layer", "bhoopatam_error"),
    call = NULL
  )
}
