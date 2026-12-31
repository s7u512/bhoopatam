# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Asking OpenStreetMap's Overpass service for map data.

# The server the user chose, as an option or in the environment. There is no default yet. The address
# can hold the user's key, so messages only ever show the server's name (see host_of()).
overpass_url <- function() {
  url <- getOption("bhoopatam.overpass_url", Sys.getenv("BHOOPATAM_OVERPASS_URL"))
  if (identical(url, "")) abort_no_server()
  if (!rlang::is_string(url) || !grepl("^https?://[^/]+/", url)) {
    cli::cli_abort(
      c(
        "The map server's address is not a full web address.",
        "i" = "It should look like {.val https://example.org/api/interpreter}.",
        "i" = "It is set in {.code options(bhoopatam.overpass_url = )} or {.envvar BHOOPATAM_OVERPASS_URL}."
      ),
      class = c("bhoopatam_error_no_server", "bhoopatam_error"),
      call = NULL
    )
  }
  url
}

abort_no_server <- function() {
  cli::cli_abort(
    c(
      "No map server is chosen, so the map cannot be downloaded.",
      "i" = "Set the address of an Overpass server with {.code options(bhoopatam.overpass_url = )}.",
      "i" = "To keep your choice, set {.envvar BHOOPATAM_OVERPASS_URL} in your {.file .Renviron} file.",
      "i" = "Maps you already have work without one."
    ),
    class = c("bhoopatam_error_no_server", "bhoopatam_error"),
    call = NULL
  )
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
