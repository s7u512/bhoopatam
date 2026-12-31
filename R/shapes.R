# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Putting the pieces from several tiles (see tiles.R) on one map, in metres from its centre.

place_crs <- function(lat, lon) {
  sf::st_crs(sprintf("+proj=laea +lat_0=%.7f +lon_0=%.7f +units=m +datum=WGS84", lat, lon))
}

# The square around the centre. `grow` makes it a little larger.
place_square <- function(lat, lon, distance, grow = 1) {
  r <- distance * grow
  corners <- c(xmin = -r, ymin = -r, xmax = r, ymax = r)
  sf::st_as_sfc(sf::st_bbox(corners, crs = place_crs(lat, lon)))
}

# One layer of a map, or NULL if there is nothing of that kind on it
onto_map <- function(layer, tiles, square) {
  kind <- sub("_.*", "", layer)
  pieces <- Filter(Negate(is.null), lapply(tiles, function(tile) tile[[kind]]))
  if (length(pieces) == 0) return(NULL)
  shapes <- if (kind == "roads") join_roads(pieces) else do.call(c, pieces)
  shapes <- sf::st_transform(sf::st_set_crs(shapes, 3857), sf::st_crs(square))
  if (kind == "roads") {
    if (layer == "roads_driving") shapes <- only_driving(shapes)
    return(if (nrow(shapes) > 0) shapes)
  }
  # Joining comes first, so that the edges of the tiles disappear
  on_page <- only_polygons(sf::st_intersection(sf::st_union(shapes), square))
  if (length(on_page) > 0) on_page
}

# The same as rbind(), which takes almost a minute for the roads of a large map
join_roads <- function(pieces) {
  sf::st_sf(
    class = unlist(lapply(pieces, function(piece) piece$class)),
    geometry = do.call(c, lapply(pieces, sf::st_geometry))
  )
}

# What to call each layer in messages
layer_labels <- c(
  roads_driving = "roads", roads_all = "roads and paths",
  sea = "sea", water = "inland water", parks = "parks"
)

road_classes <- c("motorway", "primary", "secondary", "tertiary", "residential", "path")

# The tiles' road types to ours. NA is for what is not a road, such as railways and ferries, and for
# roads that are still being built.
road_class <- function(class, subclass) {
  ours <- c(
    motorway = "motorway", trunk = "primary", primary = "primary", secondary = "secondary",
    tertiary = "tertiary", minor = "residential", service = "path", track = "path",
    path = "path", busway = "path"
  )
  type <- unname(ours[class])
  type[subclass %in% c("corridor", "platform")] <- NA
  type
}

only_driving <- function(roads) roads[roads$class != "path", ]

only_polygons <- function(x) {
  # Cutting can leave lines and points, where a shape only touches the edge
  x <- x[!sf::st_is_empty(x) & sf::st_dimension(x) == 2]
  if (all(sf::st_is(x, c("POLYGON", "MULTIPOLYGON")))) return(x)
  sf::st_collection_extract(x, "POLYGON")
}
