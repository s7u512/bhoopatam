# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

test_that("a place is only downloaded once, and every layer comes with it", {
  local_test_cache()
  servers <- fake_servers()

  kochi <- fetch_kochi()
  expect_equal(servers$asked, c("place", "map", rep("tile", 16)))
  expect_equal(fetch_kochi(), kochi)
  expect_length(servers$asked, 18)
  expect_named(kochi$layers, c("roads", "sea", "water", "parks"))
  expect_false(any(vapply(kochi$layers, is.null, NA)))
  expect_true("path" %in% kochi$layers$roads$class)

  fetch_kochi(refresh = TRUE)
  expect_length(servers$asked, 36)
})

test_that("if the download stops halfway, what arrived is kept and only the rest is fetched", {
  local_test_cache()
  left <- 10
  servers <- fake_servers(list(tile = function(url) {
    left <<- left - 1
    if (left < 0) return(says(504)(url))
    list(status = 200, content = unpack(tile_data(url)))
  }))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi()))

  left <- Inf
  servers$asked <- character()
  expect_message(
    fetch_place("Kochi", "India", distance = 2500), "new part of the map, about 38%"
  )
  expect_equal(servers$asked, c("map", rep("tile", 6)))
})

test_that("a busy server is asked again", {
  local_test_cache()
  tries <- 0
  fake_servers(list(map = function(url) {
    tries <<- tries + 1
    if (tries < 3) return(says(429)(url))
    list(status = 200, content = unpack(charToRaw("{\"tiles\": [\"https://maps.example/{z}/{x}/{y}.pbf\"]}")))
  }))
  fetch_kochi()
  expect_equal(tries, 3)
})

test_that("an answer that is not a map is not taken as one", {
  local_test_cache()
  page <- "<html>Sorry!</html>"
  fake_servers(list(tile = page))
  expect_error(fetch_kochi(), class = "bhoopatam_error_incomplete")
  expect_length(list.files(cache_dir("tiles")), 0)
  fake_servers(list(map = page))
  expect_error(fetch_kochi(), class = "bhoopatam_error_incomplete")
})

test_that("a server that goes silent is asked once more, and is not blamed on the connection", {
  local_test_cache()
  servers <- fake_servers(list(map = says("silent")))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi()))
  expect_equal(sum(servers$asked == "map"), 2)

  expect_equal(server_trouble(simpleError("Operation timed out after 130000 ms")), "silent")
  expect_null(server_trouble(simpleError("Connection timed out after 15000 ms")))
})

test_that("a server that refuses the connection is asked once more, and then left alone", {
  local_test_cache()
  servers <- fake_servers()
  fetch_kochi()
  servers <- fake_servers(list(map = says("refused")))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi(refresh = TRUE)))
  expect_equal(sum(servers$asked == "map"), 2)

  # Running it again does not reach the server, but what was downloaded still works
  servers <- fake_servers()
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi(refresh = TRUE)))
  expect_false("map" %in% servers$asked)
  expect_s3_class(fetch_kochi()$layers$roads, "sf")

  # Other servers are not affected, and the rest comes to an end
  expect_false(recently_refused(nominatim_url()))
  assign(host_of(tiles_url()), Sys.time() - refusal_rest - 1, envir = refusals_seen)
  expect_s3_class(fetch_kochi(refresh = TRUE)$layers$roads, "sf")
})

test_that("a refusal is not blamed on the user's connection", {
  expect_equal(server_trouble(simpleError("Failed to connect to example.org:443")), "refused")
  expect_null(server_trouble(simpleError("Could not resolve host: example.org")))
})

test_that("another map server can be used, and its key is never shown", {
  local_test_cache()
  servers <- fake_servers(list(tile = says(403)))
  withr::local_options(bhoopatam.tiles_url = NULL)
  withr::local_envvar(BHOOPATAM_TILES_URL = "https://other.example/SECRET-KEY/{z}/{x}/{y}.pbf")
  message <- tryCatch(fetch_kochi(), error = function(e) paste(format(e), collapse = " "))
  # It says where the tiles are, so there is nothing to ask first. A mistake is not repeated.
  expect_equal(servers$asked, c("place", "tile"))
  expect_match(servers$urls[2], "^https://other.example/SECRET-KEY/14/[0-9]+/[0-9]+.pbf$")
  expect_match(message, "403")
  expect_no_match(message, "SECRET")

  withr::local_envvar(BHOOPATAM_TILES_URL = "maps.example/SECRET-KEY/planet")
  expect_snapshot(error = TRUE, tiles_url())
})

test_that("one download stays within what the server allows", {
  local_test_cache()
  servers <- fake_servers(list(tile = function(url) {
    list(status = 200, content = structure(raw(), sent = 30e6))
  }))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi()))
  expect_equal(sum(servers$asked == "tile"), 2)
  expect_error(tiles_for(89, 0, 20000), "too large")
})

test_that("a downloaded place works offline, and a new one says why it cannot", {
  local_test_cache()
  fake_servers()
  fetch_kochi()

  local_mocked_bindings(http_request = function(url, ...) {
    abort_unreachable(url, "Could not resolve host")
  })
  expect_s3_class(fetch_kochi()$layers$roads, "sf")
  expect_snapshot(error = TRUE, fetch_place("Chennai", "India"))
})

test_that("a place without a coast has no sea, and says so if one is asked for", {
  local_test_cache()
  fake_servers(list(tile = says(200)))
  kochi <- fetch_kochi()
  expect_named(kochi$layers, c("roads", "sea", "water", "parks"))
  expect_null(kochi$layers$sea)
  expect_equal(format(kochi)[2], "On the map: nothing")
  expect_message(poster(kochi) + layer_sea(), "no sea")
})

test_that("the place's names in other languages are kept", {
  local_test_cache()
  fake_servers()
  kochi <- fetch_kochi()
  expect_equal(kochi$local_names[["ml"]], "\u0d15\u0d4a\u0d1a\u0d4d\u0d1a\u0d3f")
  expect_equal(kochi$country, "India")
})

test_that("an unknown place stops, unless a centre is given", {
  local_test_cache()
  fake_servers(list(place = "[]"))
  expect_error(fetch_kochi(), class = "bhoopatam_error_not_found")
  home <- fetch_kochi(lat = 9.95, lon = 76.25)
  expect_equal(c(home$lat, home$lon), c(9.95, 76.25))
  expect_equal(home$name, "Kochi")
})

test_that("coordinates can come first, with a name or without", {
  local_test_cache()
  servers <- fake_servers()
  get <- function(...) suppressMessages(fetch_place(..., distance = 2500))

  named <- get(9.95, 76.25, "Kochi", "India")
  expect_equal(c(named$lat, named$lon), c(9.95, 76.25))
  expect_equal(named$name, "Kochi")
  expect_true("ml" %in% names(named$local_names))
  expect_equal(servers$asked[1], "place")
  # The same as naming them
  expect_equal(get("Kochi", "India", lat = 9.95, lon = 76.25), named)

  servers$asked <- character()
  alone <- get(9.95, 76.25)
  expect_equal(servers$asked, "reverse")
  expect_equal(alone$name, "Kochi")
  expect_equal(c(alone$lat, alone$lon), c(9.95, 76.25))
})

test_that("places are looked up at most once a second, and another server can be used", {
  local_test_cache()
  servers <- fake_servers()
  find_place("Kochi")
  expect_length(servers$pauses, 0)
  find_place("Aluva")
  expect_length(servers$pauses, 1)
  expect_true(servers$pauses > 0.5 && servers$pauses <= 1)
  expect_equal(host_of(servers$urls[2]), "nominatim.openstreetmap.org")

  withr::local_options(bhoopatam.nominatim_url = "https://names.example/nominatim")
  find_place_at(9.95, 76.25)
  expect_match(servers$urls[3], "https://names.example/nominatim/reverse?", fixed = TRUE)
})

test_that("everyone can be moved to another service, and trouble with that is harmless", {
  local_test_cache()
  home <- "https://nominatim.openstreetmap.org/"
  file <- function(address) sprintf("{\"nominatim\": \"%s\"}", address)
  new_session <- function(answer) {
    services$nominatim <- NULL
    fake_servers(list(services = answer), env = parent.frame())
  }

  # No file yet, no connection, and nonsense
  for (answer in list(says(404), function(url) stop("offline"), "<html>", file("not an address"))) {
    new_session(answer)
    expect_equal(nominatim_url(), home)
  }

  servers <- new_session(file("https://names.example/"))
  find_place("Kochi")
  find_place("Aluva")
  expect_equal(servers$asked, c("services", "place", "place"))
  expect_equal(host_of(servers$urls[2]), "names.example")
  # The last answer still counts when there is no new one
  new_session(says("silent"))
  expect_equal(nominatim_url(), "https://names.example/")
  # The user's own choice comes first, and then nobody is asked
  servers <- new_session(file(home))
  withr::local_options(bhoopatam.nominatim_url = "https://mine.example/")
  expect_equal(nominatim_url(), "https://mine.example/")
  expect_length(servers$asked, 0)
})

test_that("a name can have several parts", {
  local_test_cache()
  asked <- NULL
  fake_servers()
  local_mocked_bindings(find_place = function(parts) {
    asked <<- parts
    NULL
  })
  fort <- suppressMessages(
    fetch_place(9.965, 76.242, "Fort Kochi", "Kochi", "India", distance = 2500)
  )
  expect_equal(asked, c("Fort Kochi", "Kochi", "India"))
  expect_equal(c(fort$name, fort$country), c("Fort Kochi", "India"))
})

test_that("a place much larger than the map is pointed out", {
  local_test_cache()
  kerala <- sub("\"lat\"", "\"boundingbox\": [\"8.29\", \"12.80\", \"74.86\", \"77.41\"], \"lat\"", kochi_place)
  fake_servers(list(place = kerala))
  expect_message(locate(read_where(list("Kerala")), 10000), "about 500 km across")
  # Not if the centre was chosen
  expect_no_message(locate(read_where(list(10, 76.3, "Kerala")), 10000), message = "across")
})

test_that("coordinates far from the named place are pointed out, and nearby ones are not", {
  local_test_cache()
  fake_servers()
  get <- function(...) suppressMessages(fetch_place(..., "Kochi", distance = 2500))
  # Swapped
  expect_warning(get(76.25, 9.95), class = "bhoopatam_warning_far")
  expect_no_warning(get(9.95, 76.25))
  expect_equal(km_between(9.97, 76.24, 18.93, 72.83), 1063, tolerance = 0.01)
})

test_that("coordinates where there is no place need a name", {
  local_test_cache()
  fake_servers(list(reverse = "{\"error\": \"Unable to geocode\"}"))
  expect_snapshot(error = TRUE, fetch_place(15, 65))
})

test_that("a place that makes no sense is explained", {
  expect_snapshot(error = TRUE, {
    fetch_place("Kochi", "India", 5000)
    fetch_place(9.95)
    fetch_place()
    fetch_place("Kochi", dist = 5000)
  })
  expect_error(fetch_place(9.95, 76.25, lat = 9.95, lon = 76.25), "which place")
})

test_that("mistakes in the arguments are explained", {
  expect_snapshot(error = TRUE, {
    fetch_place("Kochi", distance = 30000)
    fetch_place("Kochi", lat = 9.95)
    fetch_place("Kochi", sea = TRUE)
  })
})

test_that("printing a place shows which layers it has", {
  local_test_cache()
  local_reproducible_output(unicode = TRUE)
  fake_servers()
  expect_snapshot(print(fetch_kochi()))
})
