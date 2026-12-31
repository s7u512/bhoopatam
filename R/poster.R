# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Start a poster
#'
#' `poster()` makes a blank poster of a place. Add layers to it with `+`, such as [layer_roads()]
#' and [layer_sea()], a title with [poster_title()], and
#' other colours with [theme_poster()]. Move it with [update_frame()],
#' and change its page or its place with [update_poster()]. Save it with [save_poster()]. Print it to see a preview.
#'
#' Layers are always drawn in the same order, whatever order you add them in: parks, inland water,
#' sea, roads, the fade, and then the text. Adding a part again replaces the earlier one.
#'
#' The longer side of the page always shows the full distance the place was fetched with. The
#' shorter side shows less, so nothing is stretched. Lines grow and shrink with the page.
#'
#' If you do not choose a size, the preview fills its window, as ggplot2's plots do, and shows more
#' or less of the map to fit. The page itself is still 30 by 30 cm. If you choose a size, the preview
#' keeps the shape of the page.
#'
#' Every poster credits OpenMapTiles and the OpenStreetMap contributors, as their licences require, and
#' carries a tiny bhoopatam logo.
#'
#' @param place A place from [fetch_place()].
#' @param width,height The size of the page. 30 by 30 cm if you leave them out.
#' @param units The units of `width` and `height`: `"cm"`, `"mm"`, or `"in"`.
#' @param paper A paper size instead of `width` and `height`, from `"A0"` to `"A6"`.
#' @param orientation `"portrait"` or `"landscape"`. Only used with `paper`.
#' @param download `TRUE` to download without asking, if you add a layer and the place's map is no longer
#'   kept. You will rarely need it, because a place comes with all its layers.
#' @returns A poster.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India", sea = TRUE, water = TRUE)
#' poster(kochi) + layer_sea() + layer_water() + layer_roads() + layer_fade() +
#'   poster_title() + poster_subtitle()
#' poster(kochi, paper = "A3", orientation = "landscape") + layer_roads()
#' @export
poster <- function(place, width = NULL, height = NULL, units = c("cm", "mm", "in"),
                   paper = NULL, orientation = c("portrait", "landscape"), download = FALSE) {
  check_place(place)
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  check_flag(download, "download")
  size <- page_size(width, height, units, paper, orientation)
  structure(
    list(
      place = place, width = size[[1]], height = size[[2]],
      size_chosen = !is.null(paper) || !is.null(width) || !is.null(height),
      layers = list(), theme = read_theme("bhoopatam_dark"), download = download
    ),
    class = "bhoopatam_poster"
  )
}

# ISO 216, short and long side in cm
paper_sizes <- list(
  A0 = c(84.1, 118.9), A1 = c(59.4, 84.1), A2 = c(42, 59.4), A3 = c(29.7, 42),
  A4 = c(21, 29.7), A5 = c(14.8, 21), A6 = c(10.5, 14.8)
)

# Width and height in cm
page_size <- function(width, height, units, paper, orientation) {
  if (!is.null(paper)) {
    if (!is.null(width) || !is.null(height)) {
      cli::cli_abort("Give {.arg paper}, or {.arg width} and {.arg height}, not both.", call = NULL)
    }
    paper <- rlang::arg_match0(toupper(paper), names(paper_sizes), arg_nm = "paper")
    size <- paper_sizes[[paper]]
    return(if (orientation == "landscape") rev(size) else size)
  }
  to_cm <- c(cm = 1, mm = 0.1, "in" = 2.54)[[units]]
  size <- c(width %||% (30 / to_cm), height %||% (30 / to_cm))
  if (!is.numeric(size) || length(size) != 2 || !all(is.finite(size)) ||
    any(size * to_cm < 5 | size * to_cm > 200)) {
    cli::cli_abort("The page must be between 5 and 200 cm on each side.", call = NULL)
  }
  size * to_cm
}

#' @export
`+.bhoopatam_poster` <- function(e1, e2) {
  if (!missing(e2) && inherits(e2, "bhoopatam_poster")) {
    cli::cli_abort(
      c(
        "A poster cannot be added to another poster.",
        "i" = "{.fn update_frame} and {.fn update_poster} return a whole poster.",
        "i" = "To move or zoom the map with {.code +}, use {.fn poster_frame}."
      ),
      call = NULL
    )
  }
  if (missing(e2) || !inherits(e2, "bhoopatam_part")) {
    cli::cli_abort(
      c(
        "Only bhoopatam's own parts can be added to a poster.",
        "i" = "These are the functions that start with {.code layer_} or {.code poster_}, and {.fn theme_poster}."
      ),
      call = NULL
    )
  }
  add_part(e2, e1)
}

# How each kind of part changes the poster
add_part <- function(part, poster) UseMethod("add_part")

#' @export
print.bhoopatam_poster <- function(x, ...) {
  seen$last <- x
  grid::grid.newpage()
  grid::grid.draw(grid::gTree(poster = x, drawn = new.env(), cl = "bhoopatam_preview"))
  invisible(x)
}

# grid calls this each time the preview is drawn, including when its window changes size
#' @importFrom grid makeContent
#' @export
makeContent.bhoopatam_preview <- function(x) {
  window <- c(
    grid::convertWidth(grid::unit(1, "npc"), "cm", valueOnly = TRUE),
    grid::convertHeight(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  )
  if (any(window < 1)) return(x) # nothing can be seen in a window this small
  key <- paste(round(window, 2), collapse = "x")
  if (is.null(x$drawn[[key]])) x$drawn[[key]] <- preview_picture(x$poster, window)
  grid::setChildren(x, grid::gList(grid::rasterGrob(x$drawn[[key]], interpolate = TRUE)))
}

# A page of the default size takes the shape of the window, as ggplot2's plots do. A page whose size
# was chosen keeps its shape. It is drawn at its true size and then shrunk, so its lines look as
# they will on paper.
preview_picture <- function(poster, window) {
  if (!poster$size_chosen) {
    poster$width <- window[1]
    poster$height <- window[2]
  }
  capture_poster(poster, dpi = min(200, 1800 / (max(poster$width, poster$height) / 2.54)))
}

capture_poster <- function(poster, dpi) {
  before <- grDevices::dev.cur()
  capture <- ragg::agg_capture(poster$width, poster$height, units = "cm", res = dpi)
  device <- grDevices::dev.cur()
  on.exit({
    grDevices::dev.off(device)
    if (before > 1) grDevices::dev.set(before)
  })
  draw_poster(poster)
  capture(native = TRUE)
}
