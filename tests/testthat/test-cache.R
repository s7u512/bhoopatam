# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Puts a pretend place in the cache, with one square of its own and any others, used hours ago
add_place <- function(name, row, bytes = 4000, hours_ago = 0, also = NULL) {
  own <- square_path("sea", data.frame(row = row, column = 0))
  cache_write(NULL, own)
  writeBin(raw(bytes), own)
  suppressMessages(remember_use(list(name = name, country = "India"), c(own, also)))
  Sys.setFileTime(own, Sys.time() - hours_ago * 3600)
  own
}

test_that("a full cache drops what was unused for longest, but never what is in use", {
  local_test_cache()
  oldest <- add_place("Oldest", 1, hours_ago = 9)
  older <- add_place("Older", 2, hours_ago = 5)
  recent <- add_place("Recent", 3, hours_ago = 1)

  expect_message(trim_cache(keep = oldest, limit = 9000), "cache was full")
  expect_equal(file.exists(c(oldest, older, recent)), c(TRUE, FALSE, TRUE))
  expect_silent(trim_cache(keep = oldest, limit = 9000))
  expect_equal(cache_info()$place, c("Recent", "Oldest"))
})

test_that("removing a place keeps the squares that another place uses", {
  local_test_cache()
  shared <- add_place("Kochi", 1, hours_ago = 2)
  own <- add_place("Aluva", 2, also = shared)

  expect_message(cache_clear("Delhi"), "not in the cache")
  expect_message(cache_clear("aluva"), "download it again")
  expect_equal(file.exists(c(shared, own)), c(TRUE, FALSE))
  expect_equal(cache_info()$place, "Kochi")

  suppressMessages(cache_clear())
  expect_false(file.exists(shared))
  expect_equal(nrow(cache_info()), 0)
})

test_that("a damaged file in the cache is downloaded again", {
  local_test_cache()
  servers <- fake_servers()
  fetch_kochi()
  damaged <- list.files(cache_dir("squares"), recursive = TRUE, full.names = TRUE)[1]
  writeLines("not a map", damaged)
  expect_s3_class(fetch_kochi()$layers$roads, "sf")
  expect_equal(sum(servers$asked == "roads_driving"), 2)
})
