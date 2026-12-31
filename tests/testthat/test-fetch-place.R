# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

test_that("a place is only downloaded once, and more layers can be added later", {
  local_test_cache()
  servers <- fake_servers()

  fetch_kochi(sea = TRUE)
  expect_equal(servers$asked, c("place", "roads_driving", "sea"))
  fetch_kochi(sea = TRUE)
  expect_length(servers$asked, 3)
  kochi <- fetch_kochi(sea = TRUE, water = TRUE)
  expect_equal(servers$asked[-(1:3)], "water")
  expect_named(kochi$layers, c("roads", "sea", "water"))

  fetch_kochi(refresh = TRUE)
  expect_equal(servers$asked[-(1:4)], c("place", "roads_driving"))
})

test_that("driving roads are taken from all roads if those are already there", {
  local_test_cache()
  some <- "{\"elements\": [
    {\"type\": \"way\", \"tags\": {\"highway\": \"primary\"}, \"geometry\": [{\"lat\": 9.96, \"lon\": 76.24}, {\"lat\": 9.97, \"lon\": 76.24}]},
    {\"type\": \"way\", \"tags\": {\"highway\": \"footway\"}, \"geometry\": [{\"lat\": 9.96, \"lon\": 76.25}, {\"lat\": 9.97, \"lon\": 76.25}]}]}"
  servers <- fake_servers(list(roads_all = some))

  expect_equal(fetch_kochi(roads = "all")$layers$roads$class, c("primary", "path"))
  driving <- fetch_kochi()
  expect_equal(driving$layers$roads$class, "primary")
  expect_equal(driving$road_type, "driving")
  expect_equal(servers$asked, c("place", "roads_all"))
})

test_that("if one layer fails, the others are kept and only it is fetched again", {
  local_test_cache()
  working <- FALSE
  servers <- fake_servers(list(water = function() {
    if (working) list(status = 200, text = empty_answer) else list(status = 504, text = "")
  }))

  expect_error(fetch_kochi(sea = TRUE, water = TRUE), class = "bhoopatam_error_incomplete")
  expect_snapshot(error = TRUE, fetch_kochi(sea = TRUE, water = TRUE, parks = TRUE))

  working <- TRUE
  servers$asked <- character()
  kochi <- fetch_kochi(sea = TRUE, water = TRUE)
  expect_equal(servers$asked, "water")
  expect_named(kochi$layers, c("roads", "sea", "water"))
})

test_that("a busy server is asked again", {
  local_test_cache()
  tries <- 0
  fake_servers(list(sea = function() {
    tries <<- tries + 1
    if (tries < 3) list(status = 429, text = "") else list(status = 200, text = empty_answer)
  }))
  fetch_kochi(sea = TRUE)
  expect_equal(tries, 3)
})

test_that("an answer that ran out of time is not taken as a map", {
  local_test_cache()
  cut_short <- "{\"elements\": [], \"remark\": \"runtime error: Query timed out\"}"
  fake_servers(list(sea = cut_short))
  expect_error(fetch_kochi(sea = TRUE), class = "bhoopatam_error_incomplete")
})

test_that("a server that goes silent is asked once more, and is not blamed on the connection", {
  local_test_cache()
  servers <- fake_servers(list(sea = function() list(status = "silent", text = "")))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi(sea = TRUE)))
  expect_equal(sum(servers$asked == "sea"), 2)

  expect_equal(server_trouble(simpleError("Operation timed out after 130000 ms")), "silent")
  expect_null(server_trouble(simpleError("Connection timed out after 15000 ms")))
})

test_that("a server that refuses the connection is asked once more, and then left alone", {
  local_test_cache()
  refusing <- TRUE
  servers <- fake_servers(list(sea = function() {
    if (refusing) list(status = "refused", text = "") else list(status = 200, text = empty_answer)
  }))
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi(sea = TRUE)))
  expect_equal(sum(servers$asked == "sea"), 2)

  # Running it again does not reach the server, but what was downloaded still works
  refusing <- FALSE
  expect_snapshot(error = TRUE, suppressMessages(fetch_kochi(sea = TRUE)))
  expect_equal(sum(servers$asked == "sea"), 2)
  expect_named(fetch_kochi()$layers, "roads")

  # Other servers are not affected, and the rest comes to an end
  expect_false(recently_refused(nominatim_url()))
  assign(host_of(overpass_url()), Sys.time() - refusal_rest - 1, envir = refusals_seen)
  expect_named(fetch_kochi(sea = TRUE)$layers, c("roads", "sea"))
})

test_that("a refusal is not blamed on the user's connection", {
  expect_equal(server_trouble(simpleError("Failed to connect to example.org:443")), "refused")
  expect_null(server_trouble(simpleError("Could not resolve host: example.org")))
})

test_that("without a map server, nothing is downloaded, but kept maps still work", {
  local_test_cache()
  servers <- fake_servers()
  fetch_kochi()
  servers$asked <- character()

  withr::local_options(bhoopatam.overpass_url = NULL)
  withr::local_envvar(BHOOPATAM_OVERPASS_URL = NA)
  expect_named(fetch_kochi()$layers, "roads")
  expect_snapshot(error = TRUE, fetch_kochi(sea = TRUE))
  expect_length(servers$asked, 0)

  withr::local_envvar(BHOOPATAM_OVERPASS_URL = "https://maps.example/api/interpreter")
  expect_named(fetch_kochi(sea = TRUE)$layers, c("roads", "sea"))
})

test_that("a map server's address that is not one is explained, without showing a key", {
  withr::local_options(bhoopatam.overpass_url = "maps.example/SECRET-KEY/interpreter")
  expect_snapshot(error = TRUE, overpass_url())
})

test_that("a mistake in the request is not repeated", {
  local_test_cache()
  servers <- fake_servers(list(roads_driving = function() list(status = 400, text = "")))
  expect_error(fetch_kochi(), class = "bhoopatam_error_incomplete")
  expect_equal(sum(servers$asked == "roads_driving"), 1)
})

test_that("a downloaded place works offline, and a new one says why it cannot", {
  local_test_cache()
  fake_servers()
  fetch_kochi()

  local_mocked_bindings(http_request = function(url, ...) {
    abort_unreachable(url, "Could not resolve host")
  })
  expect_named(fetch_kochi()$layers, "roads")
  expect_snapshot(error = TRUE, fetch_place("Chennai", "India"))
})

test_that("a place without a coast has no sea", {
  local_test_cache()
  fake_servers(list(sea = empty_answer))
  kochi <- fetch_kochi(sea = TRUE)
  expect_true("sea" %in% names(kochi$layers))
  expect_null(kochi$layers$sea)
  expect_match(format(kochi)[2], "sea (none here)", fixed = TRUE)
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
    fetch_place("Kochi", distance = 25000)
    fetch_place("Kochi", lat = 9.95)
    fetch_place("Kochi", sea = "yes")
    fetch_place("Kochi", roads = "walking")
  })
})

test_that("printing a place shows which layers it has", {
  local_test_cache()
  local_reproducible_output(unicode = TRUE)
  fake_servers()
  expect_snapshot(print(fetch_kochi(water = TRUE)))
})
