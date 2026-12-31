# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Makes inst/countries.rds from Unicode's CLDR: the names of countries in many languages, and the
# language of each country that has only one. Run it in the project's folder:
# Rscript data-raw/countries.R

version <- "49.1.0"

# Returns the folder that an archive was unpacked in
unpack_cldr <- function(name) {
  folder <- tempfile()
  dir.create(folder)
  archive <- file.path(folder, "cldr.tgz")
  source <- "https://registry.npmjs.org/%s/-/%s-%s.tgz"
  curl::curl_download(sprintf(source, name, name, version), archive)
  utils::untar(archive, exdir = folder)
  file.path(folder, "package")
}

# Names --------------------------------------------------------------------------------------

folder <- unpack_cldr("cldr-localenames-full")
files <- Sys.glob(file.path(folder, "main/*/territories.json"))
names(files) <- basename(dirname(files))
# Languages, and scripts such as "zh-Hant", but not regions such as "en-IN"
files <- files[grepl("^[a-z]{2,3}(-[A-Z][a-z]{3})?$", names(files))]

countries <- lapply(names(files), function(language) {
  all <- jsonlite::fromJSON(files[[language]])$main[[language]]$localeDisplayNames$territories
  all <- unlist(all)
  # Two letters are a country, and digits are a part of the world. A name that is only the code has not
  # been translated.
  all[grepl("^[A-Z]{2}$", names(all)) & all != names(all)]
})
names(countries) <- names(files)
countries <- countries[lengths(countries) > 0]

# Languages ----------------------------------------------------------------------------------

info <- jsonlite::fromJSON(
  file.path(unpack_cldr("cldr-core"), "supplemental/territoryInfo.json"),
  simplifyVector = FALSE
)$supplemental$territoryInfo

only_language <- vapply(info, function(country) {
  official <- Filter(
    function(x) isTRUE(x[["_officialStatus"]] %in% c("official", "de_facto_official")),
    country$languagePopulation
  )
  # "zh_Hant" and "zh" are one language
  languages <- unique(sub("_.*", "", names(official)))
  if (length(languages) == 1) languages else NA_character_
}, "")
only_language <- only_language[!is.na(only_language) & nchar(names(only_language)) == 2]

saveRDS(
  list(names = countries, only_language = only_language), "inst/countries.rds",
  compress = "xz"
)
