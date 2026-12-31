# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Keeping downloaded places, so each is only downloaded once.
#
# <cache>/places/<hash>.rds            what a name was found to be
# <cache>/fonts/<name>/                fonts from Google Fonts
# <cache>/places/<lat>_<lon>_<m>/      one folder per centre and distance:
#     place.rds                         its names and position
#     <layer>.rds                      one file per layer; a layer with nothing in it is kept too
#     used                             an empty file whose date says when it was last used

cache_limit <- 200e6 # bytes

cache_dir <- function(...) file.path(tools::R_user_dir("bhoopatam", "cache"), ...)

place_dir <- function(lat, lon, distance) {
  cache_dir("places", sprintf("%.5f_%.5f_%d", lat, lon, as.integer(round(distance))))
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

cached_places <- function() {
  dirs <- list.dirs(cache_dir("places"), recursive = FALSE)
  rows <- lapply(dirs, function(dir) {
    place <- cache_read(file.path(dir, "place.rds"))$value
    files <- list.files(dir, full.names = TRUE)
    layers <- setdiff(sub("\\.rds$", "", basename(files)), c("place", "used"))
    used <- file.path(dir, "used")
    data.frame(
      place = place$name %||% NA_character_,
      country = place$country %||% NA_character_,
      distance_km = (place$distance %||% NA_real_) / 1000,
      layers = paste(sort(layers), collapse = ", "),
      size_mb = round(sum(file.size(files)) / 1e6, 1),
      last_used = if (file.exists(used)) file.mtime(used) else as.POSIXct(0, origin = "1970-01-01"),
      dir = dir,
      bytes = sum(file.size(files))
    )
  })
  if (length(rows) == 0) {
    return(data.frame(
      place = character(), country = character(), distance_km = numeric(), layers = character(),
      size_mb = numeric(), last_used = as.POSIXct(character()), dir = character(), bytes = numeric()
    ))
  }
  all <- do.call(rbind, rows)
  all[order(all$last_used, decreasing = TRUE), , drop = FALSE]
}

# Removes the places unused for longest until the rest fit. The one in use always stays.
trim_cache <- function(keep, limit = cache_limit) {
  places <- cached_places()
  removed <- character()
  for (i in rev(seq_len(nrow(places)))) {
    if (sum(places$bytes[!places$dir %in% removed]) <= limit) break
    if (normalizePath(places$dir[i]) == normalizePath(keep)) next
    unlink(places$dir[i], recursive = TRUE)
    removed <- c(removed, places$dir[i])
  }
  if (length(removed) > 0) {
    names <- places$place[places$dir %in% removed]
    cli::cli_inform("The cache was full, so {.val {names}} {?was/were} removed from it.")
  }
  invisible(removed)
}

#' See or empty the cache
#'
#' [fetch_place()] keeps what it downloads, so each place is only downloaded once. The cache holds
#' up to 200 MB. When it is full, the places you have gone longest without using are removed.
#'
#' @param place The name of a place to remove, as `cache_info()` shows it. If you leave it out,
#'   everything is removed, including fonts from Google Fonts.
#' @returns `cache_info()` returns a data frame with one row for each downloaded map.
#'   `cache_clear()` returns the number of maps it removed, invisibly.
#' @examples
#' cache_info()
#' @export
cache_info <- function() {
  places <- cached_places()
  places <- places[setdiff(names(places), c("dir", "bytes"))]
  rownames(places) <- NULL
  places
}

#' @rdname cache_info
#' @export
cache_clear <- function(place = NULL) {
  places <- cached_places()
  if (is.null(place)) {
    unlink(cache_dir(), recursive = TRUE)
  } else {
    check_text(place, "place")
    places <- places[tolower(places$place) %in% tolower(place), , drop = FALSE]
    if (nrow(places) == 0) {
      cli::cli_inform("{.val {place}} is not in the cache.")
      return(invisible(0L))
    }
    unlink(places$dir, recursive = TRUE)
  }
  cli::cli_inform("Removed {nrow(places)} map{?s} from the cache.")
  invisible(nrow(places))
}
