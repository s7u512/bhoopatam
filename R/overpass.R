# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Asking OpenStreetMap's Overpass service for map data.

overpass_url <- function() {
  getOption("bhoopatam.overpass_url", "https://overpass-api.de/api/interpreter")
}

driving_types <- c(
  "motorway", "trunk", "primary", "secondary", "tertiary",
  "unclassified", "residential", "living_street"
)

# What to ask for, for each layer
overpass_filters <- function(layer) {
  both <- function(x) c(paste0("way", x), paste0("relation", x))
  switch(layer,
    roads_driving = sprintf(
      "way[\"highway\"~\"^((%s)|(%s)_link)$\"]",
      paste(driving_types, collapse = "|"), paste(driving_types[1:5], collapse = "|")
    ),
    roads_all = paste0(
      "way[\"highway\"][\"area\"!=\"yes\"][\"highway\"!~\"^(proposed|construction|abandoned|",
      "razed|platform|raceway|corridor|elevator|rest_area|services|bus_stop)$\"]"
    ),
    sea = "way[\"natural\"=\"coastline\"]",
    water = both(c("[\"natural\"~\"^(water|bay|strait)$\"]", "[\"waterway\"=\"riverbank\"]")),
    parks = both(c(
      "[\"leisure\"~\"^(park|garden|nature_reserve|golf_course)$\"]",
      "[\"landuse\"~\"^(grass|forest|recreation_ground)$\"]",
      "[\"natural\"=\"wood\"]"
    ))
  )
}

layer_labels <- c(
  roads_driving = "roads", roads_all = "roads and paths",
  sea = "coastline", water = "inland water", parks = "parks"
)

# `boxes` is a list of bounding boxes in degrees. Returns the answer's list of map elements. An
# element that is in several boxes comes only once.
fetch_overpass <- function(layer, boxes) {
  areas <- vapply(boxes, function(box) {
    sprintf("(%f,%f,%f,%f);", box[["ymin"]], box[["xmin"]], box[["ymax"]], box[["xmax"]])
  }, "")
  wanted <- outer(overpass_filters(layer), areas, paste0)
  query <- paste0(
    "[out:json][timeout:120];(",
    paste0(wanted, collapse = ""),
    ");out geom qt;"
  )
  text <- request_politely(
    overpass_url(),
    body = paste0("data=", curl::curl_escape(query)),
    what = layer_labels[[layer]],
    failed = overpass_problem
  )
  jsonlite::fromJSON(text, simplifyVector = FALSE)$elements
}

# Overpass can answer "200 OK" after running out of time or memory, with only a remark inside.
overpass_problem <- function(res) {
  end <- substr(res$text, max(1, nchar(res$text) - 1000), nchar(res$text))
  if (grepl("\"remark\"", end, fixed = TRUE)) {
    return("It ran out of time or memory")
  }
  if (!grepl("^\\s*\\{", substr(res$text, 1, 50))) {
    return("Its answer was not map data")
  }
  NULL
}
