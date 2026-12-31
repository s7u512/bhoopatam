# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Download the map of a place
#'
#' Finds a place and downloads its map, made from OpenStreetMap data. It can be a city, a village, a
#' neighbourhood, or a landmark. What it downloads is kept (see [cache_info()]), so asking again is
#' quick and works offline.
#'
#' There are three ways to say which place you want:
#'
#' * A name, as in `fetch_place("Munnar", "India")`. Add as many parts as you need to find the right
#'   one, as in `fetch_place("Fort Kochi", "Kochi", "India")`. If several places match, the first is
#'   used. Its full address is shown, so you can check it.
#' * Coordinates and a name, as in `fetch_place(18.9277, 72.8342, "Mumbai", "India")`. The map is
#'   centred on the coordinates, and the name is used for the title. You can paste coordinates as a
#'   map website gives them: latitude first, then longitude.
#' * Only coordinates, as in `fetch_place(18.9277, 72.8342)`. The name of the town or city there is
#'   looked up.
#'
#' Everything after the place must be given by its name, such as `distance = 5000`.
#'
#' One download brings every layer, so you can also leave out the sea, inland water, and parks here,
#' and add them to the poster later. The first download takes a few seconds for most cities, and can
#' take a few minutes for the largest maps.
#'
#' The map comes from [OpenFreeMap](https://openfreemap.org), which is free and runs on donations. If
#' it is busy, `fetch_place()` waits and tries again a few times before it gives up. If it refuses
#' the connection, it is left alone for 15 minutes, or until you restart R. To use another server
#' with the same kind of map (vector tiles in the OpenMapTiles layout), set its address with
#' `options(bhoopatam.tiles_url = )`, or as `BHOOPATAM_TILES_URL` in your `.Renviron` file. It can
#' include a key.
#'
#' Places are found by OpenStreetMap's Nominatim service, at most one a second. Please follow its
#' [usage policy](https://operations.osmfoundation.org/policies/nominatim/): it is not for looking up
#' long lists of places. To use another Nominatim server, set its address with
#' `options(bhoopatam.nominatim_url = )`, or as `BHOOPATAM_NOMINATIM_URL` in your `.Renviron` file.
#'
#' @param ... The place: its name in one or more parts, such as `"Munnar", "India"`; or a latitude
#'   and a longitude in degrees, optionally followed by its name.
#' @param distance How far the map reaches, in metres, from the centre to the farther edges of the
#'   page. From 500 to 25,000 (25 km).
#' @param roads `"driving"` for roads that cars use, or `"all"` to add lanes and footpaths.
#' @param sea,water,parks `TRUE` to include the sea, inland water (lakes, rivers, and backwaters),
#'   or parks (with gardens, grass, woods, and golf courses).
#' @param lat,lon The centre of the map, in degrees. The same as giving coordinates first.
#' @param refresh `TRUE` to download everything you ask for again, even if you have it.
#' @returns A place, ready to be made into a poster. Print it to see which layers it has.
#' @section Data:
#' The map data is copyright OpenStreetMap contributors, and is available under the
#' [Open Database Licence](https://www.openstreetmap.org/copyright). It is arranged by
#' [OpenMapTiles](https://openmaptiles.org).
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India", sea = TRUE, water = TRUE)
#' kochi
#' make_poster(kochi, sea = TRUE, water = TRUE)
#'
#' # Centred on a point you choose, and closer
#' fetch_place(18.9277, 72.8342, "Mumbai", "India", distance = 5000)
#' @export
fetch_place <- function(..., distance = 10000, roads = c("driving", "all"),
                       sea = FALSE, water = FALSE, parks = FALSE,
                       lat = NULL, lon = NULL, refresh = FALSE) {
  where <- read_where(list(...), lat, lon)
  check_distance(distance)
  roads <- rlang::arg_match(roads)
  check_flag(sea, "sea")
  check_flag(water, "water")
  check_flag(parks, "parks")
  check_flag(refresh, "refresh")

  place <- locate(where, distance, refresh)
  wanted <- c(paste0("roads_", roads), c("sea", "water", "parks")[c(sea, water, parks)])
  fetch_layers(place, distance, wanted, refresh)
}

# Sorts out the place: some text, two numbers, or two numbers and then some text. Returns a list
# with the parts of its name, lat, and lon. Any of them may be NULL.
read_where <- function(given, lat = NULL, lon = NULL) {
  unknown <- setdiff(names(given), "")
  if (length(unknown) > 0) {
    cli::cli_abort("{.fn fetch_place} has no argument called {.arg {unknown}}.", call = NULL)
  }
  numbers <- vapply(given, is.numeric, NA)
  if (any(numbers)) {
    if (!identical(which(numbers), 1:2) || !is.null(lat) || !is.null(lon)) abort_unclear_place()
    lat <- given[[1]]
    lon <- given[[2]]
    given <- given[-(1:2)]
  }
  check_centre(lat, lon)
  is_text <- vapply(given, function(x) {
    is.character(x) && length(x) == 1 && !is.na(x) && nzchar(trimws(x))
  }, NA)
  if (!all(is_text) || (length(given) == 0 && is.null(lat))) abort_unclear_place()
  list(parts = if (length(given) > 0) trimws(unlist(given)), lat = lat, lon = lon)
}

abort_unclear_place <- function() {
  cli::cli_abort(
    c(
      "Could not make out which place you want.",
      "i" = "Give a name: {.code fetch_place(\"Mumbai\", \"India\")}",
      "i" = "or coordinates: {.code fetch_place(18.9277, 72.8342, \"Mumbai\", \"India\")}",
      "i" = "Everything after the place needs its name, such as {.code distance = 5000}."
    ),
    call = NULL
  )
}

# Where the place is and what it is called, from the cache if it was asked for before
locate <- function(where, distance, refresh = FALSE) {
  own_centre <- !is.null(where$lat)
  by_name <- !is.null(where$parts)
  question <- if (by_name) tolower(where$parts) else sprintf("%.5f", c(where$lat, where$lon))
  path <- cache_dir("names", paste0(rlang::hash(question), ".rds"))
  place <- if (!refresh) cache_read(path)$value
  if (is.null(place)) {
    place <- if (by_name) find_place(where$parts) else find_place_at(where$lat, where$lon)
    if (!is.null(place)) cache_write(place, path)
  }

  if (is.null(place)) {
    if (!by_name) abort_nowhere()
    if (!own_centre) abort_not_found(where$parts)
    place <- place_by_hand(where$parts)
  } else {
    cli::cli_inform("Found {place$address}.")
    place$home <- c(place$lat, place$lon)
    if (own_centre && by_name) warn_if_far(place, where$lat, where$lon)
    if (!own_centre) mention_size(place, distance)
  }
  if (own_centre) {
    place$lat <- where$lat
    place$lon <- where$lon
  }
  place
}

# For a place that OpenStreetMap does not know, the last part of its name is taken for the country
place_by_hand <- function(parts) {
  cli::cli_inform("OpenStreetMap does not know {.val {parts[1]}}, so it has no local names.")
  list(
    name = parts[1], country = if (length(parts) > 1) parts[length(parts)] else NA_character_,
    local_names = NULL, address = paste(parts, collapse = ", "), size_km = NA_real_
  )
}

much_larger <- 100 # km across

# A state or a country does not fit on a map
mention_size <- function(place, distance) {
  if (is.na(place$size_km) || place$size_km < much_larger) return(invisible())
  cli::cli_inform(c(
    "i" = "{place$name} is about {signif(place$size_km, 2)} km across.",
    " " = "This map only shows what is within {distance / 1000} km of its centre."
  ))
}

far_away <- 50 # km

# `home` is where OpenStreetMap puts the place
warn_if_far <- function(place, lat, lon) {
  if (is.null(place$home)) return(invisible())
  km <- km_between(lat, lon, place$home[1], place$home[2])
  if (km <= far_away) return(invisible())
  away <- format(signif(km, 3), big.mark = ",")
  cli::cli_warn(
    c(
      "This centre is about {away} km from {place$name}.",
      "i" = "Did you mean another place, or swap the two numbers? Latitude comes first."
    ),
    class = "bhoopatam_warning_far"
  )
}

abort_nowhere <- function() {
  cli::cli_abort(
    c(
      "OpenStreetMap knows no town or city at these coordinates.",
      "i" = "Add a name for the title: {.code fetch_place(lat, lon, \"Name\")}.",
      "i" = "Or check that the numbers are not swapped. Latitude comes first."
    ),
    class = c("bhoopatam_error_not_found", "bhoopatam_error"),
    call = NULL
  )
}

abort_not_found <- function(parts) {
  query <- paste(parts, collapse = ", ")
  cli::cli_abort(
    c(
      "Could not find {.val {query}}.",
      "i" = "Check the spelling, or give the centre yourself with {.arg lat} and {.arg lon}."
    ),
    class = c("bhoopatam_error_not_found", "bhoopatam_error"),
    call = NULL
  )
}

# Puts the layers on a map, downloading only the tiles that are missing
fetch_layers <- function(place, distance, wanted, refresh = FALSE) {
  square <- place_square(place$lat, place$lon, distance)
  tiles <- tiles_for(place$lat, place$lon, distance)
  got <- gather_tiles(tiles, refresh)
  layers <- list()
  for (layer in wanted) {
    shape <- onto_map(layer, got$tiles, square)
    if (got$downloaded && is.null(shape)) mention_nothing(layer)
    layers[layer] <- list(shape)
  }
  remember_use(place, tile_path(tiles))
  new_place(c(place, distance = distance), layers)
}

mention_nothing <- function(layer) {
  cli::cli_inform(switch(layer,
    sea = "There is no coastline here, so this map has no sea.",
    "OpenStreetMap has no {layer_labels[[layer]]} here."
  ))
}

# The place object ----------------------------------------------------------------------------

# What is known about a place, apart from its map
place_details <- function(place) {
  place[c("name", "country", "country_code", "local_names", "address", "size_km", "home", "lat", "lon")]
}

# The layers a place has, by the names they are fetched with
layer_keys <- function(place) {
  sub("^roads$", paste0("roads_", place$road_type), names(place$layers))
}

new_place <- function(details, layers) {
  roads <- grep("^roads_", names(layers), value = TRUE)
  names(layers)[names(layers) == roads] <- "roads"
  structure(
    c(details, list(road_type = sub("^roads_", "", roads), layers = layers)),
    class = "bhoopatam_place"
  )
}

#' @export
format.bhoopatam_place <- function(x, ...) {
  place <- paste(c(x$name, if (!is.na(x$country)) x$country), collapse = ", ")
  marks <- vapply(c("roads", "sea", "water", "parks"), function(layer) {
    label <- if (layer == "roads") sprintf("roads (%s)", x$road_type) else layer
    if (!layer %in% names(x$layers)) return(paste(cli::symbol$cross, label))
    none <- if (is.null(x$layers[[layer]])) " (none here)" else ""
    paste0(cli::symbol$tick, " ", label, none)
  }, "")
  c(
    sprintf("%s (%s), %s km", place, format_position(x$lat, x$lon), signif(x$distance / 1000, 3)),
    paste(marks, collapse = "   ")
  )
}

#' @export
print.bhoopatam_place <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}

format_position <- function(lat, lon) {
  sprintf(
    "%.4f\u00b0 %s, %.4f\u00b0 %s",
    abs(lat), if (lat < 0) "S" else "N", abs(lon), if (lon < 0) "W" else "E"
  )
}
