# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Save a poster
#'
#' Saves a poster as a PNG, SVG, or PDF file. The format is determined by the file extension.
#' Existing files are overwritten.
#'
#' If no page size is supplied, the page size of the poster is used.
#'
#' In SVG and PDF files, text is converted to outlines. It does not require the font, and cannot be
#' edited as text.
#'
#' @param poster A poster created with [poster()] or [make_poster()].
#' @param path Path of the file, such as `"kochi.png"`. Multiple paths can be supplied to save
#'   multiple formats.
#' @param width,height,paper Page size. By default, the page size of the poster. Supply `width` and
#'   `height`, or a `paper` size from `"A0"` to `"A6"`.
#' @param dpi Resolution of PNG files, in dots per inch.
#' @inheritParams poster
#' @returns `path`, invisibly.
#' @inheritSection poster Attribution
#' @seealso [last_poster()] to save the last poster displayed.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India")
#' p <- poster(kochi) + layer_sea() + layer_roads() + poster_title()
#' save_poster(p, "kochi.png")
#' save_poster(p, c("kochi.pdf", "kochi.svg"), paper = "A3")
#' @export
save_poster <- function(poster, path, width = NULL, height = NULL, units = c("cm", "mm", "in"),
                        paper = NULL, orientation = c("portrait", "landscape"), dpi = 300) {
  check_poster(poster)
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  if (!is.null(paper) || !is.null(width) || !is.null(height)) {
    size <- page_size(width, height, units, paper, orientation)
    poster$width <- size[[1]]
    poster$height <- size[[2]]
  }
  formats <- check_paths(path)
  check_dpi(dpi, poster, formats)

  for (i in seq_along(path)) save_as(poster, path[i], formats[i], dpi)
  size <- paste(format(c(poster$width, poster$height), trim = TRUE), collapse = " \u00d7 ")
  cli::cli_inform("Saved {.path {path}} ({size} cm).")
  invisible(path)
}

# Returns each file's format, after checking that all of them can be written
check_paths <- function(path) {
  if (!is.character(path) || length(path) == 0 || anyNA(path)) {
    cli::cli_abort("{.arg path} must be a file name, such as {.val kochi.png}.", call = NULL)
  }
  formats <- tolower(tools::file_ext(path))
  unknown <- !formats %in% c("png", "svg", "pdf")
  if (any(unknown)) {
    cli::cli_abort(
      "{.path {path[unknown]}} must end in {.val .png}, {.val .svg}, or {.val .pdf}.",
      call = NULL
    )
  }
  folders <- unique(dirname(path.expand(path)))
  missing <- folders[!dir.exists(folders)]
  if (length(missing) > 0) {
    cli::cli_abort("The folder {.path {missing}} does not exist.", call = NULL)
  }
  formats
}

most_pixels <- 30000 # along one side

check_dpi <- function(dpi, poster, formats) {
  if (!is_number(dpi) || dpi < 20) {
    cli::cli_abort("{.arg dpi} must be a number of at least 20. 300 is usual.", call = NULL)
  }
  pixels <- max(poster$width, poster$height) / 2.54 * dpi
  if ("png" %in% formats && pixels > most_pixels) {
    cli::cli_abort(
      c(
        "A PNG file of this size and {.arg dpi} would be too large.",
        "i" = "Use a lower {.arg dpi}, or save it as a PDF, which is sharp at any size."
      ),
      call = NULL
    )
  }
}

# Drawn to one side first, so a failure never leaves half a file or spoils an earlier one
save_as <- function(poster, path, format, dpi) {
  draft <- tempfile(fileext = paste0(".", format))
  on.exit(unlink(draft))
  width <- poster$width / 2.54
  height <- poster$height / 2.54
  before <- grDevices::dev.cur()
  switch(format,
    png = ragg::agg_png(draft, width, height, units = "in", res = dpi),
    svg = svglite::svglite(draft, width, height),
    pdf = grDevices::pdf(draft, width, height, version = "1.7", title = poster$place$name)
  )
  device <- grDevices::dev.cur()
  tryCatch(draw_poster(poster), finally = {
    # If drawing failed, closing the file warns about that as well
    suppressWarnings(grDevices::dev.off(device))
    if (before > 1) grDevices::dev.set(before)
  })
  if (!file.copy(draft, path.expand(path), overwrite = TRUE)) {
    cli::cli_abort("Could not write to {.path {path}}.", call = NULL)
  }
}
