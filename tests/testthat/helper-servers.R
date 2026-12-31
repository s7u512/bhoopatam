# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Stand-ins for the map servers, so no test needs the internet.

test_data <- function(name) {
  paste(readLines(test_path("data", name), encoding = "UTF-8", warn = FALSE), collapse = "\n")
}

empty_answer <- "{\"elements\": []}"

kochi_place <- "[{\"lat\": \"9.9679032\", \"lon\": \"76.2444378\", \"name\": \"Kochi\",
  \"display_name\": \"Kochi, Ernakulam, Kerala, India\", \"address\": {\"country\": \"India\"},
  \"namedetails\": {\"name\": \"Kochi\", \"name:en\": \"Kochi\",
    \"name:ml\": \"\u0d15\u0d4a\u0d1a\u0d4d\u0d1a\u0d3f\"}}]"

# Which layer a request is for, or "place" for a name, or "reverse" for the name at coordinates
requested <- function(url, body) {
  if (is.null(body)) return(if (grepl("/reverse?", url, fixed = TRUE)) "reverse" else "place")
  query <- curl::curl_unescape(body)
  layers <- names(layer_labels)
  layers[vapply(layers, function(l) grepl(overpass_filters(l)[1], query, fixed = TRUE), NA)]
}

# Answers requests from `answers`, a list named by layer, and keeps a record of what was asked.
# An answer is some text, or a function that returns list(status, text) or stops.
fake_servers <- function(answers = list(), env = parent.frame()) {
  answers <- utils::modifyList(
    list(
      place = kochi_place,
      # One place, and not a list of them
      reverse = sub("^\\[(.*)\\]$", "\\1", kochi_place),
      roads_driving = test_data("kochi-roads_driving.json"),
      roads_all = test_data("kochi-roads_driving.json"),
      sea = test_data("kochi-sea.json"),
      water = test_data("kochi-water.json"),
      parks = empty_answer
    ),
    answers
  )
  record <- new.env()
  record$asked <- character()
  record$pauses <- numeric()
  testthat::local_mocked_bindings(
    pause = function(seconds) record$pauses <- c(record$pauses, seconds),
    http_request = function(url, body = NULL, timeout = 130) {
      what <- requested(url, body)
      record$asked <- c(record$asked, what)
      record$urls <- c(record$urls, url)
      answer <- answers[[what]]
      if (is.function(answer)) answer() else list(status = 200, text = answer)
    },
    .env = env
  )
  record
}

# A cache of its own for each test, no waiting between tries, and no memory of earlier refusals
local_test_cache <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  withr::local_envvar(R_USER_CACHE_DIR = dir, .local_envir = env)
  withr::local_options(
    bhoopatam.retry_waits = c(0, 0),
    bhoopatam.overpass_url = "https://maps.example/SECRET-KEY/interpreter",
    .local_envir = env
  )
  forget <- function() {
    rm(list = ls(refusals_seen), envir = refusals_seen)
    lookups$last <- NULL
  }
  forget()
  withr::defer(forget(), envir = env)
  dir
}

fetch_kochi <- function(...) suppressMessages(fetch_place("Kochi", "India", distance = 2500, ...))

is_wet <- function(shape, lon, lat) {
  point <- sf::st_transform(sf::st_sfc(sf::st_point(c(lon, lat)), crs = 4326), sf::st_crs(shape))
  lengths(sf::st_intersects(point, shape)) > 0
}

# Shapes made up in metres around a centre on the equator, given as Overpass would give them
nodes_at <- function(x, y) {
  at <- sf::st_as_sf(data.frame(x = x, y = y), coords = c("x", "y"), crs = place_crs(0, 0))
  deg <- sf::st_coordinates(sf::st_transform(at, 4326))
  lapply(seq_len(nrow(deg)), function(i) list(lat = deg[i, 2], lon = deg[i, 1]))
}

way <- function(x, y, ...) list(type = "way", geometry = nodes_at(x, y), ...)

covers <- function(shape, x, y) {
  point <- sf::st_sfc(sf::st_point(c(x, y)), crs = sf::st_crs(shape))
  lengths(sf::st_intersects(point, shape)) > 0
}
