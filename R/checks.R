# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Checking what the user typed. Each check stops with a message that names the argument.

check_text <- function(x, arg, optional = FALSE) {
  if (optional && is.null(x)) return(invisible())
  if (is.character(x) && length(x) == 1 && !is.na(x) && nzchar(trimws(x))) return(invisible())
  cli::cli_abort("{.arg {arg}} must be some text, such as {.val Kochi}.", call = NULL)
}

check_flag <- function(x, arg) {
  if (isTRUE(x) || isFALSE(x)) return(invisible())
  cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = NULL)
}

is_number <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x)

# How far a map can reach, in metres
closest <- 500
widest <- 25000

check_distance <- function(x) {
  if (!is_number(x) || x < closest || x > widest) {
    cli::cli_abort(
      c(
        "{.arg distance} must be between 500 and 25,000 metres.",
        "i" = "It is measured from the centre to the farther edges of the page."
      ),
      call = NULL
    )
  }
}

check_centre <- function(lat, lon) {
  if (is.null(lat) && is.null(lon)) return(invisible())
  if (is.null(lat) || is.null(lon)) {
    cli::cli_abort("Give both {.arg lat} and {.arg lon}, or neither.", call = NULL)
  }
  if (!is_number(lat) || abs(lat) > 85 || !is_number(lon) || abs(lon) > 180) {
    cli::cli_abort(
      "{.arg lat} and {.arg lon} must be in degrees, such as 9.9679 and 76.2444.",
      call = NULL
    )
  }
}

`%||%` <- function(x, y) if (is.null(x)) y else x
