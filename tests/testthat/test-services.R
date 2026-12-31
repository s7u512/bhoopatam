# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

test_that("everyone can be moved to another service, and trouble with that is harmless", {
  local_test_cache()
  withr::local_options(bhoopatam.tiles_url = NULL)
  new_session <- function(answer) {
    services$known <- NULL
    fake_servers(list(services = answer), env = parent.frame())
  }
  addresses <- function() list(nominatim = nominatim_url(), tiles = tiles_url())

  # No file yet, no connection, and nonsense
  nonsense <- "{\"nominatim\": \"not an address\", \"tiles\": 3}"
  for (answer in list(says(404), function(url) stop("offline"), "<html>", "[]", nonsense)) {
    new_session(answer)
    expect_equal(addresses(), first_services)
  }

  # One of them moves, and the file is only read once
  servers <- new_session("{\"nominatim\": \"https://names.example/\", \"new\": \"https://x.example/\"}")
  find_place("Kochi")
  find_place("Aluva")
  expect_equal(servers$asked, c("services", "place", "place"))
  expect_equal(host_of(servers$urls[2]), "names.example")
  moved <- list(nominatim = "https://names.example/", tiles = first_services$tiles)
  expect_equal(addresses(), moved)
  # The last answer still counts when there is no new one
  new_session(says("silent"))
  expect_equal(addresses(), moved)

  # The user's own choice comes first, and then nobody is asked
  servers <- new_session("{}")
  withr::local_options(
    bhoopatam.nominatim_url = "https://mine.example/", bhoopatam.tiles_url = "https://mine.example/map"
  )
  expect_equal(addresses(), list(nominatim = "https://mine.example/", tiles = "https://mine.example/map"))
  expect_length(servers$asked, 0)
})

test_that("the file in the repository says what the package expects", {
  file <- test_path("..", "..", "services.json")
  skip_if_not(file.exists(file), "Only in the repository")
  expect_named(jsonlite::fromJSON(file), names(first_services))
})
