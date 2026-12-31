# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Which services the package uses, unless the user chose others.
#
# Nominatim may ask us to stop using it, and any free service can close. Changing services.json in our
# repository then moves everyone to another service, without an update of the package.

services_url <- "https://raw.githubusercontent.com/s7u512/bhoopatam/main/services.json"

# The addresses when this version was made
first_services <- list(
  nominatim = "https://nominatim.openstreetmap.org/",
  tiles = "https://tiles.openfreemap.org/planet"
)

services <- new.env(parent = emptyenv()) # what the file said, so it is only asked once a session

our_service <- function(name) {
  if (is.null(services$known)) {
    path <- cache_dir("services.rds")
    said <- ask_services()
    if (length(said) > 0) cache_write(said, path)
    # Without an answer, the last one still counts
    services$known <- utils::modifyList(
      first_services, if (length(said) > 0) said else as.list(cache_read(path)$value)
    )
  }
  services$known[[name]]
}

# The addresses in the file. Any that is missing or makes no sense is left out, and trouble of any kind
# must never stop a poster.
ask_services <- function() {
  tryCatch(
    {
      res <- http_request(services_url, timeout = 5)
      said <- if (res$status == 200) jsonlite::fromJSON(as_text(res$content), simplifyVector = FALSE)
      makes_sense <- function(x) rlang::is_string(x) && grepl("^https://[^/]+/", x)
      Filter(makes_sense, as.list(said)[names(first_services)])
    },
    error = function(e) NULL
  )
}
