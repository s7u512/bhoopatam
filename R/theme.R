# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

#' Set the colours of a poster
#'
#' `theme_poster()` applies a theme. `list_themes()` lists the themes included in the package.
#'
#' @section Custom themes:
#' A theme is defined in a JSON file with a colour for each part of the poster:
#'
#' ```json
#' {
#'   "name": "My Theme",
#'   "bg": "#FAF8F5",
#'   "text": "#2C2C2C",
#'   "sea": "#429EF5",
#'   "water": "#42C2F5",
#'   "parks": "#2FA34A80",
#'   "fade": "#FAF8F5",
#'   "road_motorway": "#8B2500",
#'   "road_primary": "#8B2500",
#'   "road_secondary": "#6A6A6A",
#'   "road_tertiary": "#909090",
#'   "road_residential": "#B8B8B8",
#'   "road_path": "#A39C92"
#' }
#' ```
#'
#' `bg` is the background colour. Colours can include an alpha channel, as in `"#2FA34A80"`. `bg`,
#' `text`, and the road colours are required, except `road_path`. Other colours are derived from
#' these if not supplied. Themes created for maptoposter are also supported.
#'
#' @param theme Name of a theme, as listed by `list_themes()`, or path to a JSON file.
#' @param ... Individual colours to change, such as `sea = "#081428"`. The names are those used in
#'   theme files.
#' @returns `theme_poster()` returns a part to add to a poster with `+`. `list_themes()` returns a
#'   data frame.
#' @seealso [make_poster()], which has a `theme` argument.
#' @examples
#' list_themes()
#' @examplesIf interactive()
#' kochi <- fetch_place("Kochi", "India")
#' poster(kochi) + layer_sea() + layer_roads() + theme_poster("laterite")
#' poster(kochi) + layer_sea() + layer_roads() + theme_poster("blueprint", sea = "#081428")
#' @export
theme_poster <- function(theme = "bhoopatam_dark", ...) {
  check_text(theme, "theme")
  colours <- check_colours(read_theme(theme), list(...))
  structure(list(kind = "theme", colours = colours), class = c("bhoopatam_theme", "bhoopatam_part"))
}

#' @export
add_part.bhoopatam_theme <- function(part, poster) {
  poster$theme <- part$colours
  poster
}

#' @rdname theme_poster
#' @export
list_themes <- function() {
  files <- list.files(themes_dir(), pattern = "\\.json$")
  themes <- lapply(sub("\\.json$", "", files), function(theme) {
    colours <- read_theme(theme)
    data.frame(
      theme = theme, name = colours$name, kind = if (is_dark(colours)) "dark" else "light"
    )
  })
  all <- do.call(rbind, themes)
  all <- all[order(all$kind != "light", !grepl("^bhoopatam", all$theme), all$theme), ]
  rownames(all) <- NULL
  all
}

is_dark <- function(theme) contrast(theme$bg, "#FFFFFF") > contrast(theme$bg, "#000000")

themes_dir <- function() system.file("themes", package = "bhoopatam", mustWork = TRUE)

theme_colours <- c(
  "bg", "text", "fade", "sea", "water", "parks", "road_motorway", "road_primary",
  "road_secondary", "road_tertiary", "road_residential", "road_path"
)
needed_colours <- c(
  "bg", "text", "road_motorway", "road_primary", "road_secondary", "road_tertiary",
  "road_residential"
)

# A theme by its name or path, checked, with every colour filled in
read_theme <- function(theme) {
  is_path <- grepl("\\.json$", theme, ignore.case = TRUE)
  path <- if (is_path) path.expand(theme) else file.path(themes_dir(), paste0(theme, ".json"))
  if (!file.exists(path)) abort_no_theme(theme, is_path)
  colours <- tryCatch(
    as.list(jsonlite::fromJSON(path)),
    error = function(e) {
      cli::cli_abort(
        c("Could not read the theme {.path {theme}}.", "x" = "It is not a valid JSON file."),
        parent = e, call = NULL
      )
    }
  )
  # maptoposter calls the fade `gradient_color`, and has two entries that are not needed here
  if (is.null(colours$fade)) colours$fade <- colours$gradient_color
  colours[c("gradient_color", "description", "road_default")] <- NULL
  name <- colours$name %||% sub("\\.json$", "", basename(path), ignore.case = TRUE)
  colours$name <- NULL
  complete_theme(check_colours(list(name = name), colours))
}

abort_no_theme <- function(theme, is_path) {
  if (is_path) cli::cli_abort("There is no file at {.path {theme}}.", call = NULL)
  known <- sub("\\.json$", "", list.files(themes_dir()))
  close <- known[utils::adist(tolower(theme), known) <= 3]
  cli::cli_abort(
    c(
      "There is no theme called {.val {theme}}.",
      "i" = if (length(close) > 0) "Did you mean {.val {close}}?",
      "i" = "{.fn list_themes} shows them all. For your own, give the path of a JSON file."
    ),
    call = NULL
  )
}

# Puts the new colours into the theme, after checking their names and values
check_colours <- function(theme, new) {
  if (length(new) == 0) return(theme)
  unknown <- setdiff(names(new) %||% "", theme_colours)
  if (length(unknown) > 0) {
    cli::cli_abort(
      c(
        "{.val {unknown}} {?is/are} not {?a colour/colours} of a theme.",
        "i" = "The names are: {.val {theme_colours}}."
      ),
      call = NULL
    )
  }
  for (part in names(new)) {
    if (!is_colour(new[[part]])) {
      cli::cli_abort(
        c("The theme's {.field {part}} must be a colour.", "i" = "Write it like {.val #429EF5}."),
        call = NULL
      )
    }
  }
  theme[names(new)] <- new
  theme
}

is_colour <- function(x) {
  is.character(x) && length(x) == 1 && !is.na(x) &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
}

complete_theme <- function(theme) {
  missing <- setdiff(needed_colours, names(theme))
  if (length(missing) > 0) {
    cli::cli_abort("The theme {.val {theme$name}} has no {.val {missing}}.", call = NULL)
  }
  # Between the paper and the text
  tint <- function(share) {
    grDevices::rgb(grDevices::colorRamp(c(theme$bg, theme$text))(share), maxColorValue = 255)
  }
  theme$water <- theme$water %||% theme$sea %||% tint(0.2)
  theme$sea <- theme$sea %||% theme$water
  theme$parks <- theme$parks %||% tint(0.1)
  theme$fade <- theme$fade %||% theme$bg
  theme$road_path <- theme$road_path %||% theme$road_residential
  theme[c("name", theme_colours)]
}
