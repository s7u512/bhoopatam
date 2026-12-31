# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Finding a place by name, with OpenStreetMap's Nominatim service.

# Its usage policy (https://operations.osmfoundation.org/policies/nominatim/) asks that answers are
# kept, that nobody sends more than one request a second, and that an app can move to another service
# without an update.

nominatim_url <- function() {
  url <- chosen_server("bhoopatam.nominatim_url", "BHOOPATAM_NOMINATIM_URL") %||% our_nominatim()
  sub("/*$", "/", url)
}

# If Nominatim asks us to stop using it, changing this file in our repository moves everyone to
# another service, without an update of the package.
services_url <- "https://raw.githubusercontent.com/s7u512/bhoopatam/main/services.json"

services <- new.env(parent = emptyenv()) # what the file said, so it is only asked once a session

our_nominatim <- function() {
  if (is.null(services$nominatim)) {
    path <- cache_dir("services.rds")
    said <- ask_services()
    if (!is.null(said)) cache_write(said, path)
    # Without an answer, the last one still counts
    services$nominatim <- said %||% cache_read(path)$value %||% "https://nominatim.openstreetmap.org/"
  }
  services$nominatim
}

# The address in the file, or NULL for any kind of trouble, which must never stop a poster
ask_services <- function() {
  tryCatch(
    {
      res <- http_request(services_url, timeout = 5)
      address <- if (res$status == 200) jsonlite::fromJSON(as_text(res$content))$nominatim
      if (rlang::is_string(address) && grepl("^https://[^/]+/", address)) address
    },
    error = function(e) NULL
  )
}

nominatim_details <- "&format=jsonv2&accept-language=en&addressdetails=1&namedetails=1"

lookups <- new.env(parent = emptyenv()) # when the last one was

pause <- function(seconds) Sys.sleep(seconds)

ask_nominatim <- function(question, what) {
  since <- if (is.null(lookups$last)) Inf else as.numeric(Sys.time() - lookups$last, units = "secs")
  # A clock that was set back must not cause a long wait
  if (since < 1) pause(min(1, 1 - since))
  on.exit(lookups$last <- Sys.time())
  answer <- request_politely(paste0(nominatim_url(), question, nominatim_details), what = what)
  jsonlite::fromJSON(as_text(answer), simplifyVector = FALSE)
}

# The first match for a name, or NULL if there is none.
find_place <- function(parts) {
  query <- paste(parts, collapse = ", ")
  question <- paste0("search?q=", curl::curl_escape(query), "&limit=1")
  found <- ask_nominatim(question, what = "place's position")
  if (length(found) == 0) return(NULL)
  read_place(found[[1]])
}

# The town or city that some coordinates are in, or NULL if there is none, such as at sea
find_place_at <- function(lat, lon) {
  # A zoom of 10 asks for the city, and not for the street or the state
  question <- sprintf("reverse?lat=%.6f&lon=%.6f&zoom=10", lat, lon)
  found <- ask_nominatim(question, what = "name of the place")
  if (is.null(found$lat)) return(NULL)
  place <- read_place(found)
  if (!is.na(place$name)) place
}

# Kilometres between two places, in a straight line over the ground
km_between <- function(lat1, lon1, lat2, lon2) {
  rad <- pi / 180
  h <- sin((lat2 - lat1) * rad / 2)^2 +
    cos(lat1 * rad) * cos(lat2 * rad) * sin((lon2 - lon1) * rad / 2)^2
  2 * 6371 * asin(min(1, sqrt(h)))
}

read_place <- function(x) {
  names <- unlist(x$namedetails)
  local <- names[grepl("^name:[a-z]{2,3}(-[A-Za-z]+)?$", names(names))]
  if (length(local) > 0) names(local) <- sub("^name:", "", names(local))
  list(
    name = first_known(x$namedetails[["name:en"]], x$namedetails[["name"]], x$name),
    country = first_known(x$address$country),
    country_code = first_known(toupper(x$address$country_code)),
    local_names = local,
    address = x$display_name,
    lat = as.numeric(x$lat),
    lon = as.numeric(x$lon),
    size_km = box_size(as.numeric(unlist(x$boundingbox)))
  )
}

# The longer side of a bounding box, given as south, north, west, and east
box_size <- function(box) {
  if (length(box) != 4) return(NA_real_)
  middle <- mean(box[1:2])
  max(km_between(box[1], box[3], box[2], box[3]), km_between(middle, box[3], middle, box[4]))
}

# The first argument that is not empty, or NA
first_known <- function(...) {
  for (x in list(...)) if (length(x) == 1 && !is.na(x) && nzchar(x)) return(x)
  NA_character_
}
