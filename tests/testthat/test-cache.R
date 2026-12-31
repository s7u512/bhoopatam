# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Puts a pretend place of a given size in the cache, last used some hours ago
add_city <- function(name, lat, bytes, hours_ago) {
  dir <- place_dir(lat, 76, 10000)
  cache_write(list(name = name, country = "India", distance = 10000), file.path(dir, "place.rds"))
  writeBin(raw(bytes), file.path(dir, "sea.rds"))
  mark_used(dir)
  Sys.setFileTime(file.path(dir, "used"), Sys.time() - hours_ago * 3600)
  dir
}

test_that("a full cache drops the places unused for longest, but never the one in use", {
  local_test_cache()
  oldest <- add_city("Oldest", 1, 4000, hours_ago = 9)
  older <- add_city("Older", 2, 4000, hours_ago = 5)
  recent <- add_city("Recent", 3, 4000, hours_ago = 1)

  suppressMessages(trim_cache(keep = oldest, limit = 9000))
  expect_equal(dir.exists(c(oldest, older, recent)), c(TRUE, FALSE, TRUE))
  expect_silent(trim_cache(keep = oldest, limit = 9000))
})

test_that("one place, or the whole cache, can be removed", {
  local_test_cache()
  add_city("Kochi", 1, 100, 1)
  add_city("Chennai", 2, 100, 2)
  expect_equal(cache_info()$place, c("Kochi", "Chennai"))

  suppressMessages(cache_clear("kochi"))
  expect_equal(cache_info()$place, "Chennai")
  expect_message(cache_clear("Delhi"), "not in the cache")
  suppressMessages(cache_clear())
  expect_equal(nrow(cache_info()), 0)
})

test_that("a damaged file in the cache is downloaded again", {
  local_test_cache()
  servers <- fake_servers()
  kochi <- fetch_kochi()
  writeLines("not a map", file.path(place_dir(kochi$lat, kochi$lon, 2500), "roads_driving.rds"))
  expect_s3_class(fetch_kochi()$layers$roads, "sf")
  expect_equal(sum(servers$asked == "roads_driving"), 2)
})
