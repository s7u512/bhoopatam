# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Finding a place by name, with OpenStreetMap's Nominatim service.

nominatim_url <- "https://nominatim.openstreetmap.org/search"

# The first match for a name, or NULL if there is none.
find_place <- function(city, country = NULL) {
  query <- paste(c(city, country), collapse = ", ")
  url <- paste0(
    nominatim_url, "?q=", curl::curl_escape(query),
    "&format=jsonv2&limit=1&accept-language=en&addressdetails=1&namedetails=1"
  )
  text <- request_politely(url, what = "place's position")
  found <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  if (length(found) == 0) return(NULL)
  read_place(found[[1]])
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
    lon = as.numeric(x$lon)
  )
}

# The first argument that is not empty, or NA
first_known <- function(...) {
  for (x in list(...)) if (length(x) == 1 && !is.na(x) && nzchar(x)) return(x)
  NA_character_
}
