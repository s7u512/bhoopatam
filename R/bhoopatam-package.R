# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Bhoopatam: Make Map Posters of Any Place
#'
#' Bhoopatam makes print-quality map posters of any place, from OpenStreetMap data.
#' The name is Malayalam for "map".
#'
#' The quickest way to a poster is one line:
#'
#' ```r
#' make_poster("Kochi, India", sea = TRUE, water = TRUE)
#' ```
#'
#' From there:
#'
#' * Move or zoom the map with [update_frame()], and keep the result with [last_poster()].
#' * Change the colours with [theme_poster()], and the text with [poster_title()].
#' * Save it with [save_poster()].
#'
#' For more control, download a place with [fetch_place()], and build its poster piece by piece with
#' [poster()].
#'
#' **This version has not been released and may still change.** The plan is in the project's
#' [roadmap](https://github.com/s7u512/bhoopatam/blob/main/ROADMAP.md).
#'
#' @keywords internal
"_PACKAGE"
