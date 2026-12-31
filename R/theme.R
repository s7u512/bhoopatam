# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Themes: the colours of a poster, from JSON files in inst/themes/.

read_theme <- function(name) {
  path <- system.file("themes", paste0(name, ".json"), package = "bhoopatam", mustWork = TRUE)
  jsonlite::fromJSON(path)
}
