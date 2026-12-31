# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Keeping downloaded cities, so each is only downloaded once.
#
# <cache>/places/<hash>.rds            what a name was found to be
# <cache>/fonts/<name>/                fonts from Google Fonts
# <cache>/cities/<lat>_<lon>_<m>/      one folder per centre and distance:
#     city.rds                         its names and position
#     <layer>.rds                      one file per layer; a layer with nothing in it is kept too
#     used                             an empty file whose date says when it was last used

cache_limit <- 200e6 # bytes

cache_dir <- function(...) file.path(tools::R_user_dir("bhoopatam", "cache"), ...)

city_dir <- function(lat, lon, distance) {
  cache_dir("cities", sprintf("%.5f_%.5f_%d", lat, lon, as.integer(round(distance))))
}

# Written to one side first, so a stopped session never leaves half a file
cache_write <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  part <- tempfile("part-", tmpdir = dirname(path))
  on.exit(unlink(part))
  saveRDS(object, part)
  if (!file.rename(part, path)) {
    cli::cli_abort("Could not write to the cache at {.path {dirname(path)}}.", call = NULL)
  }
  invisible(path)
}

# Returns list(value = ), or NULL if it is not there or cannot be read
cache_read <- function(path) {
  if (!file.exists(path)) return(NULL)
  tryCatch(
    list(value = suppressWarnings(readRDS(path))),
    error = function(e) {
      unlink(path)
      NULL
    }
  )
}

mark_used <- function(dir) {
  file <- file.path(dir, "used")
  if (!file.exists(file)) file.create(file)
  Sys.setFileTime(file, Sys.time())
}

cached_cities <- function() {
  dirs <- list.dirs(cache_dir("cities"), recursive = FALSE)
  rows <- lapply(dirs, function(dir) {
    city <- cache_read(file.path(dir, "city.rds"))$value
    files <- list.files(dir, full.names = TRUE)
    layers <- setdiff(sub("\\.rds$", "", basename(files)), c("city", "used"))
    used <- file.path(dir, "used")
    data.frame(
      city = city$name %||% NA_character_,
      country = city$country %||% NA_character_,
      distance_km = (city$distance %||% NA_real_) / 1000,
      layers = paste(sort(layers), collapse = ", "),
      size_mb = round(sum(file.size(files)) / 1e6, 1),
      last_used = if (file.exists(used)) file.mtime(used) else as.POSIXct(0, origin = "1970-01-01"),
      dir = dir,
      bytes = sum(file.size(files))
    )
  })
  if (length(rows) == 0) {
    return(data.frame(
      city = character(), country = character(), distance_km = numeric(), layers = character(),
      size_mb = numeric(), last_used = as.POSIXct(character()), dir = character(), bytes = numeric()
    ))
  }
  all <- do.call(rbind, rows)
  all[order(all$last_used, decreasing = TRUE), , drop = FALSE]
}

# Removes the cities unused for longest until the rest fit. The one in use always stays.
trim_cache <- function(keep, limit = cache_limit) {
  cities <- cached_cities()
  removed <- character()
  for (i in rev(seq_len(nrow(cities)))) {
    if (sum(cities$bytes[!cities$dir %in% removed]) <= limit) break
    if (normalizePath(cities$dir[i]) == normalizePath(keep)) next
    unlink(cities$dir[i], recursive = TRUE)
    removed <- c(removed, cities$dir[i])
  }
  if (length(removed) > 0) {
    names <- cities$city[cities$dir %in% removed]
    cli::cli_inform("The cache was full, so {.val {names}} {?was/were} removed from it.")
  }
  invisible(removed)
}

#' See or empty the cache
#'
#' [fetch_city()] keeps what it downloads, so each city is only downloaded once. The cache holds
#' up to 200 MB. When it is full, the cities you have gone longest without using are removed.
#'
#' @param city The name of a city to remove, as `cache_info()` shows it. If you leave it out,
#'   everything is removed, including fonts from Google Fonts.
#' @returns `cache_info()` returns a data frame with one row for each downloaded map.
#'   `cache_clear()` returns the number of maps it removed, invisibly.
#' @examples
#' cache_info()
#' @export
cache_info <- function() {
  cities <- cached_cities()
  cities <- cities[setdiff(names(cities), c("dir", "bytes"))]
  rownames(cities) <- NULL
  cities
}

#' @rdname cache_info
#' @export
cache_clear <- function(city = NULL) {
  cities <- cached_cities()
  if (is.null(city)) {
    unlink(cache_dir(), recursive = TRUE)
  } else {
    check_text(city, "city")
    cities <- cities[tolower(cities$city) %in% tolower(city), , drop = FALSE]
    if (nrow(cities) == 0) {
      cli::cli_inform("{.val {city}} is not in the cache.")
      return(invisible(0L))
    }
    unlink(cities$dir, recursive = TRUE)
  }
  cli::cli_inform("Removed {nrow(cities)} map{?s} from the cache.")
  invisible(nrow(cities))
}
