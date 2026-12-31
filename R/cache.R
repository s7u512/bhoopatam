# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Keeping what was downloaded, so it is only downloaded once.
#
# <cache>/names/<hash>.rds                    where a place is and what it is called
# <cache>/squares/<layer>/<row>_<column>.rds  the map, in squares (see squares.R). A square with
#                                             nothing in it is kept too. The file's date says when
#                                             it was last used.
# <cache>/places/<hash>.rds                   which squares each place uses
# <cache>/fonts/<name>/                       fonts from Google Fonts

cache_limit <- 200e6 # bytes, for the map

cache_dir <- function(...) file.path(tools::R_user_dir("bhoopatam", "cache"), ...)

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

# Notes which squares a place uses, and that they were used now
remember_use <- function(place, files) {
  files <- files[file.exists(files)]
  Sys.setFileTime(files, Sys.time())
  path <- cache_dir("places", paste0(rlang::hash(c(place$name, place$country)), ".rds"))
  before <- cache_read(path)$value
  # Kept without the folder in front, in case the cache is moved
  squares <- union(before$squares, file.path(basename(dirname(files)), basename(files)))
  cache_write(list(name = place$name, country = place$country, squares = squares), path)
  trim_cache(keep = files)
}

# Every kept square, with its size and when it was last used
kept_squares <- function() {
  squares <- list.files(cache_dir("squares"), pattern = "\\.rds$", recursive = TRUE)
  info <- file.info(cache_dir("squares", squares), extra_cols = FALSE)
  data.frame(square = squares, bytes = info$size, used = info$mtime)
}

# Removes the squares unused for longest until the rest fit. The ones in use always stay.
trim_cache <- function(keep, limit = cache_limit) {
  squares <- kept_squares()
  squares <- squares[order(squares$used), ]
  too_much <- sum(squares$bytes) - limit
  in_use <- normalizePath(cache_dir("squares", squares$square)) %in% normalizePath(keep)
  spare <- squares[!in_use, ]
  if (too_much <= 0 || nrow(spare) == 0) return(invisible())
  # As many of the oldest as are needed
  enough <- cumsum(c(0, spare$bytes))[seq_len(nrow(spare))] < too_much
  unlink(cache_dir("squares", spare$square[enough]))
  cli::cli_inform("The cache was full, so maps you had not used for a while were removed from it.")
}

# One row for each place that still has squares, the last used first
kept_places <- function() {
  squares <- kept_squares()
  files <- list.files(cache_dir("places"), pattern = "\\.rds$", full.names = TRUE)
  rows <- lapply(files, function(file) {
    place <- cache_read(file)$value
    own <- squares[squares$square %in% place$squares, ]
    if (nrow(own) == 0) {
      unlink(file)
      return(NULL)
    }
    data.frame(
      place = place$name, country = place$country, size_mb = round(sum(own$bytes) / 1e6, 1),
      last_used = max(own$used), file = file
    )
  })
  all <- do.call(rbind, rows)
  if (is.null(all)) {
    return(data.frame(
      place = character(), country = character(), size_mb = numeric(),
      last_used = as.POSIXct(character()), file = character()
    ))
  }
  all[order(all$last_used, decreasing = TRUE), ]
}

#' See or empty the cache
#'
#' [fetch_place()] keeps what it downloads, so each part of the map is only downloaded once. The
#' cache holds up to 200 MB of maps. When it is full, the parts you have gone longest without using
#' are removed.
#'
#' Clear the cache only if you need to. The map servers are free and shared, and downloading a lot in
#' a short time can make them block you for a while.
#'
#' The map is kept in squares of about 5 km. Places that are close together share some of them, so
#' their sizes can add up to more than the cache holds.
#'
#' @param place The name of a place to remove, as `cache_info()` shows it. Squares that other places
#'   use are kept. If you leave it out, everything is removed, including fonts from Google Fonts.
#' @returns `cache_info()` returns a data frame with one row for each place. `cache_clear()` returns
#'   the number of places it removed, invisibly.
#' @examples
#' cache_info()
#' @export
cache_info <- function() {
  places <- kept_places()
  places$file <- NULL
  rownames(places) <- NULL
  places
}

#' @rdname cache_info
#' @export
cache_clear <- function(place = NULL) {
  places <- kept_places()
  if (is.null(place)) {
    unlink(cache_dir(), recursive = TRUE)
  } else {
    check_text(place, "place")
    chosen <- tolower(places$place) %in% tolower(place)
    if (!any(chosen)) {
      cli::cli_inform("{.val {place}} is not in the cache.")
      return(invisible(0L))
    }
    squares_of <- function(files) {
      unlist(lapply(files, function(file) cache_read(file)$value$squares))
    }
    alone <- setdiff(squares_of(places$file[chosen]), squares_of(places$file[!chosen]))
    unlink(cache_dir("squares", alone))
    unlink(places$file[chosen])
    places <- places[chosen, ]
  }
  cli::cli_inform(c(
    "Removed {nrow(places)} place{?s} from the cache.",
    "i" = if (nrow(places) > 0) {
      "To use {cli::qty(nrow(places))}{?it/them} again, you will have to download {?it/them} again."
    },
    "i" = if (nrow(places) > 0) {
      "Many downloads in a short time can make a map server block you for a while."
    }
  ))
  invisible(nrow(places))
}
