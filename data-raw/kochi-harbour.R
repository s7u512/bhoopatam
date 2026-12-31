# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Makes the small map extract of Kochi's harbour that the tests use, so they need no internet.
# Run from the package's folder: Rscript data-raw/kochi-harbour.R
#
# The answers are real ones from OpenStreetMap, made smaller: shorelines are simplified (more so
# far from the harbour), distant islands and minor roads are dropped, and so are unused tags.

pkgload::load_all(quiet = TRUE)

lat <- 9.9679032
lon <- 76.2444378
near <- place_square(lat, lon, 4000)
box <- sf::st_bbox(sf::st_transform(place_square(lat, lon, 2500, grow = 1.05), 4326))

simplify_nodes <- function(nodes, drop_far = FALSE) {
  m <- node_matrix(nodes)
  if (is.null(m)) return(NULL)
  line <- sf::st_transform(sf::st_sfc(sf::st_linestring(m), crs = 4326), sf::st_crs(near))
  is_near <- lengths(sf::st_intersects(line, near)) > 0
  # Only whole islands can go. One piece of a longer shoreline is needed to close it.
  whole <- all(m[1, ] == m[nrow(m), ])
  if (drop_far && whole && !is_near) return(NULL)
  line <- sf::st_simplify(line, dTolerance = if (is_near) 8 else 250, preserveTopology = TRUE)
  m <- round(sf::st_coordinates(sf::st_transform(line, 4326))[, 1:2], 6)
  lapply(seq_len(nrow(m)), function(i) list(lat = m[i, 2], lon = m[i, 1]))
}

shrink <- function(element) {
  keep <- c("highway", "natural", "waterway", "name")
  small <- list(type = element$type, id = element$id, tags = element$tags[names(element$tags) %in% keep])
  if (element$type == "way") {
    small$geometry <- simplify_nodes(element$geometry)
    return(if (!is.null(small$geometry)) small)
  }
  members <- lapply(element$members, function(m) {
    if (m$type != "way" || is.null(m$geometry)) return(NULL)
    nodes <- simplify_nodes(m$geometry, drop_far = identical(m$role, "inner"))
    if (!is.null(nodes)) list(type = "way", role = m$role, geometry = nodes)
  })
  small$members <- Filter(Negate(is.null), members)
  small
}

for (layer in c("roads_driving", "sea", "water")) {
  elements <- fetch_overpass(layer, list(box))
  if (layer == "roads_driving") {
    main <- vapply(elements, function(e) road_class(e$tags$highway) != "residential", NA)
    elements <- elements[main]
  }
  elements <- Filter(Negate(is.null), lapply(elements, shrink))
  text <- jsonlite::toJSON(list(elements = elements), auto_unbox = TRUE, digits = 6)
  path <- file.path("tests/testthat/data", paste0("kochi-", layer, ".json"))
  writeLines(text, path)
  message(path, ": ", length(elements), " elements, ", round(file.size(path) / 1e3), " kB")
}
