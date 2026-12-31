# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Makes inst/country-names.rds from Unicode's CLDR: the names of countries in many languages.
# Run it in the project's folder: Rscript data-raw/country_names.R

version <- "49.1.0"
source <- "https://registry.npmjs.org/cldr-localenames-full/-/cldr-localenames-full-%s.tgz"

folder <- tempfile()
dir.create(folder)
archive <- file.path(folder, "cldr.tgz")
curl::curl_download(sprintf(source, version), archive)
utils::untar(archive, exdir = folder)

files <- Sys.glob(file.path(folder, "package/main/*/territories.json"))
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
saveRDS(countries, "inst/country-names.rds", compress = "xz")
