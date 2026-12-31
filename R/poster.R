# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Create a poster from layers
#'
#' `poster()` creates an empty poster of a place. Layers, text, and a theme are added with `+`, as
#' in ggplot2.
#'
#' Layers are drawn in a fixed order, regardless of the order in which they are added: parks,
#' inland water, sea, roads, fade, and text. Adding a part again replaces the earlier one.
#'
#' The longer side of the page shows the full distance of the place, and the shorter side shows
#' less. Lines and text scale with the page.
#'
#' If no page size is supplied, the preview fills the graphics window, and the page is 30 × 30 cm
#' when saved. Otherwise, the preview has the proportions of the page.
#'
#' @section Attribution:
#' Every poster includes the attribution required for OpenStreetMap and OpenMapTiles data, and the
#' Bhoopatam logo. See the [attribution
#' guidelines](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) of OpenStreetMap.
#'
#' @param place A place created with [fetch_place()].
#' @param width,height Page size. The default is 30 × 30 cm.
#' @param units Units of `width` and `height`: `"cm"`, `"mm"`, or `"in"`.
#' @param paper Paper size, from `"A0"` to `"A6"`. Used instead of `width` and `height`.
#' @param orientation `"portrait"` or `"landscape"`. Only used with `paper`.
#' @returns A poster object. Print it to display a preview, or use [save_poster()] to save it.
#' @seealso [layers], [poster_title()], and [theme_poster()] for the parts of a poster,
#'   [make_poster()] to create a complete poster, [update_poster()] to change the view, page, or
#'   place.
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India")
#' poster(kochi) + layer_sea() + layer_water() + layer_roads() + layer_fade() +
#'   poster_title() + poster_subtitle()
#' poster(kochi, paper = "A3", orientation = "landscape") + layer_roads()
#' @export
poster <- function(place, width = NULL, height = NULL, units = c("cm", "mm", "in"),
                   paper = NULL, orientation = c("portrait", "landscape")) {
  check_place(place)
  units <- rlang::arg_match(units)
  orientation <- rlang::arg_match(orientation)
  size <- page_size(width, height, units, paper, orientation)
  structure(
    list(
      place = place, width = size[[1]], height = size[[2]],
      size_chosen = !is.null(paper) || !is.null(width) || !is.null(height),
      layers = list(), theme = read_theme("bhoopatam_dark")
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
        "Only Bhoopatam's own parts can be added to a poster.",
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
