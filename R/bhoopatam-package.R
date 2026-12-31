# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Bhoopatam: Make Map Posters of Any Place
#'
#' Bhoopatam creates print-quality map posters of any place from OpenStreetMap data. The package is
#' heavily inspired by [maptoposter](https://github.com/originalankur/maptoposter) by Ankur Gupta.
#'
#' [make_poster()] creates a complete poster from the name of a place:
#'
#' ```r
#' make_poster("Kochi, India", sea = TRUE, water = TRUE)
#' ```
#'
#' Related functions:
#'
#' * [update_frame()] moves or zooms the last poster displayed, and [last_poster()] returns it.
#' * [theme_poster()] sets the colours, and [poster_title()] sets the text.
#' * [save_poster()] saves a poster as PNG, SVG, or PDF.
#' * [fetch_place()] and [poster()] build a poster from layers.
#'
#' This version is under development and has not been released. See the
#' [roadmap](https://github.com/s7u512/bhoopatam/blob/main/ROADMAP.md).
#'
#' @keywords internal
"_PACKAGE"
