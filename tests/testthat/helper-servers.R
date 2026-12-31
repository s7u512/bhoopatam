# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Stand-ins for the map servers, so no test needs the internet.

kochi_place <- "[{\"lat\": \"9.9679032\", \"lon\": \"76.2444378\", \"name\": \"Kochi\",
  \"display_name\": \"Kochi, Ernakulam, Kerala, India\", \"address\": {\"country\": \"India\"},
  \"namedetails\": {\"name\": \"Kochi\", \"name:en\": \"Kochi\",
    \"name:ml\": \"\u0d15\u0d4a\u0d1a\u0d4d\u0d1a\u0d3f\"}}]"

# What a request is for
requested <- function(url) {
  if (url == services_url) return("services")
  if (grepl("/reverse?", url, fixed = TRUE)) return("reverse")
  if (grepl("/search?", url, fixed = TRUE)) return("place")
  if (grepl("\\.pbf$", url)) "tile" else "map"
}

# The address of a tile to its file in tests/testthat/data. Only Kochi's harbour is there, and the
# rest of the world is empty.
tile_data <- function(url) {
  name <- sub(".*/14/([0-9]+)/([0-9]+)\\.pbf$", "\\1_\\2.mvt.gz", url)
  path <- test_path("data", "tiles", name)
  if (file.exists(path)) readBin(path, "raw", file.size(path)) else raw()
}

# Answers requests from `answers`, a list named by what is asked for, and keeps a record. An answer is
# some text, or a function of the address that returns list(status, content) or stops.
fake_servers <- function(answers = list(), env = parent.frame()) {
  answers <- utils::modifyList(
    list(
      services = says(404),
      place = kochi_place,
      # One place, and not a list of them
      reverse = sub("^\\[(.*)\\]$", "\\1", kochi_place),
      map = "{\"tiles\": [\"https://maps.example/SECRET-KEY/{z}/{x}/{y}.pbf\"]}",
      tile = function(url) list(status = 200, content = unpack(tile_data(url)))
    ),
    answers
  )
  record <- new.env()
  record$asked <- character()
  record$pauses <- numeric()
  testthat::local_mocked_bindings(
    pause = function(seconds) record$pauses <- c(record$pauses, seconds),
    http_request = function(url, timeout = 30) {
      what <- requested(url)
      record$asked <- c(record$asked, what)
      record$urls <- c(record$urls, url)
      answer <- answers[[what]]
      if (is.function(answer)) return(answer(url))
      list(status = 200, content = unpack(charToRaw(enc2utf8(answer))))
    },
    .env = env
  )
  record
}

says <- function(status) function(url) list(status = status, content = unpack(raw()))

# A cache of its own for each test, no waiting between tries, and no memory of earlier refusals
local_test_cache <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  withr::local_envvar(R_USER_CACHE_DIR = dir, .local_envir = env)
  withr::local_options(
    bhoopatam.retry_waits = c(0, 0),
    bhoopatam.tiles_url = "https://maps.example/SECRET-KEY/planet",
    .local_envir = env
  )
  forget <- function() {
    rm(list = ls(refusals_seen), envir = refusals_seen)
    lookups$last <- NULL
    # Most tests are not about the file with addresses, so it counts as read
    services$nominatim <- "https://nominatim.openstreetmap.org/"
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
