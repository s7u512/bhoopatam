# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Finding a place by name, with OpenStreetMap's Nominatim service.

nominatim_url <- "https://nominatim.openstreetmap.org/"
nominatim_details <- "&format=jsonv2&accept-language=en&addressdetails=1&namedetails=1"

# The first match for a name, or NULL if there is none.
find_place <- function(parts) {
  query <- paste(parts, collapse = ", ")
  url <- paste0(
    nominatim_url, "search?q=", curl::curl_escape(query), "&limit=1", nominatim_details
  )
  text <- request_politely(url, what = "place's position")
  found <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  if (length(found) == 0) return(NULL)
  read_place(found[[1]])
}

# The town or city that some coordinates are in, or NULL if there is none, such as at sea
find_place_at <- function(lat, lon) {
  # A zoom of 10 asks for the city, and not for the street or the state
  url <- paste0(
    nominatim_url, sprintf("reverse?lat=%.6f&lon=%.6f&zoom=10", lat, lon), nominatim_details
  )
  text <- request_politely(url, what = "name of the place")
  found <- jsonlite::fromJSON(text, simplifyVector = FALSE)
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
