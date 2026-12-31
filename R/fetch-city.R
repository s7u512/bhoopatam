# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Download the map of a city
#'
#' Finds a city by name and downloads its map from OpenStreetMap. What it downloads is kept (see
#' [cache_info()]), so asking again is quick and works offline. If you ask for a layer you do not
#' have yet, only that layer is downloaded.
#'
#' If several places share the name, the first match is used, and its full address is shown so you
#' can check it. To map somewhere else, add the country or state to the name, or set `lat` and
#' `lon`.
#'
#' OpenStreetMap's servers are free and shared, and a big city can take a minute or two. When a
#' server is busy, `fetch_city()` waits and tries again a few times before it gives up.
#'
#' @param city The city's name, such as `"Kochi"`.
#' @param country The country, such as `"India"`. Optional, but it helps to find the right place.
#' @param distance How far the map reaches, in metres, from the centre to the farther edges of the
#'   page. At most 20,000 (20 km).
#' @param roads `"driving"` for roads that cars use, or `"all"` to add lanes and footpaths.
#' @param sea,water,parks `TRUE` to download the sea, inland water (lakes, rivers, and backwaters),
#'   or parks (with gardens, grass, woods, and golf courses).
#' @param lat,lon The centre of the map, in degrees, if you do not want the city's own.
#' @param refresh `TRUE` to download everything you ask for again, even if you have it.
#' @returns A city, ready to be made into a poster. Print it to see which layers it has.
#' @section Data:
#' The map data is copyright OpenStreetMap contributors, and is available under the
#' [Open Database Licence](https://www.openstreetmap.org/copyright).
#' @examplesIf interactive()
#' kochi <- fetch_city("Kochi", "India", sea = TRUE, water = TRUE)
#' kochi
#' @export
fetch_city <- function(city, country = NULL, distance = 10000, roads = c("driving", "all"),
                       sea = FALSE, water = FALSE, parks = FALSE,
                       lat = NULL, lon = NULL, refresh = FALSE) {
  check_text(city, "city")
  check_text(country, "country", optional = TRUE)
  check_distance(distance)
  roads <- rlang::arg_match(roads)
  check_flag(sea, "sea")
  check_flag(water, "water")
  check_flag(parks, "parks")
  check_flag(refresh, "refresh")
  check_centre(lat, lon)

  place <- locate(city, country, lat, lon, refresh)
  wanted <- c(paste0("roads_", roads), c("sea", "water", "parks")[c(sea, water, parks)])
  fetch_layers(place, distance, wanted, refresh)
}

# Where the city is, from the cache if it was asked for before
locate <- function(city, country, lat, lon, refresh) {
  own_centre <- !is.null(lat)
  key <- rlang::hash(tolower(trimws(c(city, country))))
  path <- cache_dir("places", paste0(key, ".rds"))
  place <- if (!refresh) cache_read(path)$value
  if (is.null(place)) {
    place <- find_place(city, country)
    if (!is.null(place)) cache_write(place, path)
  }
  if (is.null(place)) {
    if (!own_centre) abort_not_found(city, country)
    cli::cli_inform("OpenStreetMap does not know {.val {city}}, so it has no local names.")
    place <- list(
      name = city, country = country %||% NA_character_, local_names = NULL, address = city
    )
  } else {
    cli::cli_inform("Found {place$address}.")
  }
  if (own_centre) {
    place$lat <- lat
    place$lon <- lon
  }
  place
}

abort_not_found <- function(city, country) {
  query <- paste(c(city, country), collapse = ", ")
  cli::cli_abort(
    c(
      "Could not find {.val {query}}.",
      "i" = "Check the spelling, or give the centre yourself with {.arg lat} and {.arg lon}."
    ),
    class = c("bhoopatam_error_not_found", "bhoopatam_error"),
    call = NULL
  )
}

# Gathers the layers, downloading only what is missing. Each is saved as soon as it arrives, so
# if one fails, the ones before it are not lost.
fetch_layers <- function(place, distance, wanted, refresh = FALSE) {
  dir <- city_dir(place$lat, place$lon, distance)
  square <- city_square(place$lat, place$lon, distance)
  layers <- list()
  for (layer in wanted) {
    kept <- if (!refresh) read_kept_layer(dir, layer)
    if (is.null(kept)) {
      shape <- rlang::try_fetch(
        download_layer(layer, place, distance, square),
        bhoopatam_error = function(cnd) abort_incomplete(layer, wanted, cnd)
      )
      cache_write(shape, file.path(dir, paste0(layer, ".rds")))
      kept <- list(value = shape)
    }
    layers[layer] <- kept["value"]
  }
  details <- c(place, distance = distance)
  cache_write(details, file.path(dir, "city.rds"))
  mark_used(dir)
  trim_cache(keep = dir)
  new_city(details, layers)
}

# "All roads" already includes the driving ones, so it can stand in for them
read_kept_layer <- function(dir, layer) {
  kept <- cache_read(file.path(dir, paste0(layer, ".rds")))
  if (is.null(kept) && layer == "roads_driving") {
    all <- cache_read(file.path(dir, "roads_all.rds"))
    if (!is.null(all)) kept <- list(value = only_driving(all$value))
  }
  kept
}

only_driving <- function(roads) {
  if (!is.null(roads)) roads[roads$class != "path", ]
}

download_layer <- function(layer, place, distance, square) {
  label <- layer_labels[[layer]]
  cli::cli_inform("Downloading the {label}. This can take a minute or two.")
  # A little more than the page, so nothing stops short of its edge
  wide <- city_square(place$lat, place$lon, distance, grow = 1.05)
  elements <- fetch_overpass(layer, sf::st_bbox(sf::st_transform(wide, 4326)))
  shape <- read_layer(layer, elements, square)
  if (is.null(shape)) {
    cli::cli_inform(switch(layer,
      sea = "There is no coastline here, so this map has no sea.",
      "OpenStreetMap has no {label} here."
    ))
  }
  shape
}

abort_incomplete <- function(layer, wanted, cnd) {
  missing <- layer_labels[wanted[seq(match(layer, wanted), length(wanted))]]
  done <- layer_labels[wanted[seq_len(match(layer, wanted) - 1)]]
  cli::cli_abort(
    c(
      "The map is not complete. Still missing: {missing}.",
      "i" = if (length(done) > 0) "Kept for next time: {done}.",
      "i" = "Run the same command again to fetch only what is missing."
    ),
    class = c("bhoopatam_error_incomplete", "bhoopatam_error"),
    parent = cnd,
    call = NULL
  )
}

# The city object ----------------------------------------------------------------------------

new_city <- function(details, layers) {
  roads <- grep("^roads_", names(layers), value = TRUE)
  names(layers)[names(layers) == roads] <- "roads"
  structure(
    c(details, list(road_type = sub("^roads_", "", roads), layers = layers)),
    class = "bhoopatam_city"
  )
}

#' @export
format.bhoopatam_city <- function(x, ...) {
  place <- paste(c(x$name, if (!is.na(x$country)) x$country), collapse = ", ")
  marks <- vapply(c("roads", "sea", "water", "parks"), function(layer) {
    label <- if (layer == "roads") sprintf("roads (%s)", x$road_type) else layer
    if (!layer %in% names(x$layers)) return(paste(cli::symbol$cross, label))
    none <- if (is.null(x$layers[[layer]])) " (none here)" else ""
    paste0(cli::symbol$tick, " ", label, none)
  }, "")
  c(
    sprintf("%s (%s), %s km", place, format_position(x$lat, x$lon), format(x$distance / 1000)),
    paste(marks, collapse = "   ")
  )
}

#' @export
print.bhoopatam_city <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}

format_position <- function(lat, lon) {
  sprintf(
    "%.4f\u00b0 %s, %.4f\u00b0 %s",
    abs(lat), if (lat < 0) "S" else "N", abs(lon), if (lon < 0) "W" else "E"
  )
}
