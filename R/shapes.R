# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Turning Overpass answers into shapes, in two steps:
#
# 1. from_overpass() makes shapes in degrees, which can be cut into squares and kept.
# 2. onto_map() puts them on a map: in metres, centred on the place.
#
# Shapes in degrees carry no projection, so sf treats them as a flat drawing. That is right for
# areas this small, and much faster.

place_crs <- function(lat, lon) {
  sf::st_crs(sprintf("+proj=laea +lat_0=%.7f +lon_0=%.7f +units=m +datum=WGS84", lat, lon))
}

# The square around the centre. `grow` makes it a little larger.
place_square <- function(lat, lon, distance, grow = 1) {
  r <- distance * grow
  corners <- c(xmin = -r, ymin = -r, xmax = r, ymax = r)
  sf::st_as_sfc(sf::st_bbox(corners, crs = place_crs(lat, lon)))
}

# Overpass elements to shapes in degrees, or NULL if there is nothing of that kind
from_overpass <- function(layer, elements) {
  switch(layer,
    roads_driving = ,
    roads_all = road_lines(elements),
    sea = coast_lines(elements),
    water = ,
    parks = joined_areas(elements)
  )
}

# Shapes in degrees to the layer of a map, or NULL if there is nothing of that kind on it
onto_map <- function(layer, shapes, square) {
  if (is.null(shapes)) return(NULL)
  shapes <- sf::st_transform(sf::st_set_crs(shapes, 4326), sf::st_crs(square))
  switch(layer,
    roads_driving = ,
    roads_all = shapes["class"],
    sea = sea_from_coast(sf::st_geometry(shapes), square),
    water = ,
    parks = {
      on_page <- only_polygons(sf::st_intersection(shapes, square))
      if (length(on_page) > 0) on_page
    }
  )
}

node_matrix <- function(nodes) {
  nodes <- Filter(Negate(is.null), nodes)
  if (length(nodes) < 2) return(NULL)
  cbind(vapply(nodes, function(p) p$lon, 0), vapply(nodes, function(p) p$lat, 0))
}

# Lines in degrees, and which of the geometries they came from
lines_sfc <- function(geometries) {
  lines <- lapply(geometries, function(g) {
    m <- node_matrix(g)
    if (!is.null(m)) sf::st_linestring(m)
  })
  keep <- !vapply(lines, is.null, NA)
  list(lines = sf::st_sfc(lines[keep]), keep = keep)
}

# OpenStreetMap's number for each element, to recognise it when it is in two squares
element_ids <- function(elements) {
  vapply(seq_along(elements), function(i) as.numeric(elements[[i]]$id %||% -i), 0)
}

# Roads --------------------------------------------------------------------------------------

road_classes <- c("motorway", "primary", "secondary", "tertiary", "residential", "path")

road_class <- function(highway) {
  type <- sub("_link$", "", highway)
  type[type == "trunk"] <- "primary"
  type[type %in% c("unclassified", "living_street")] <- "residential"
  type[!type %in% road_classes] <- "path"
  type
}

road_lines <- function(elements) {
  if (length(elements) == 0) return(NULL)
  got <- lines_sfc(lapply(elements, function(e) e$geometry))
  if (!any(got$keep)) return(NULL)
  highway <- vapply(elements[got$keep], function(e) e$tags$highway, "")
  sf::st_sf(
    id = element_ids(elements)[got$keep], class = road_class(highway), geometry = got$lines
  )
}

# "All roads" already includes the driving ones, so it can stand in for them
only_driving <- function(roads) {
  if (!is.null(roads)) roads[roads$class != "path", ]
}

# Lakes, rivers, and parks -------------------------------------------------------------------

joined_areas <- function(elements) {
  areas <- lapply(elements, function(e) if (e$type == "way") way_area(e) else relation_area(e))
  areas <- Filter(function(a) length(a) > 0, areas)
  if (length(areas) == 0) return(NULL)
  only_polygons(sf::st_union(sf::st_make_valid(do.call(c, areas))))
}

way_area <- function(element) {
  m <- node_matrix(element$geometry)
  closed <- !is.null(m) && nrow(m) >= 4 && all(m[1, ] == m[nrow(m), ])
  if (!closed) return(NULL)
  only_polygons(sf::st_make_valid(sf::st_sfc(sf::st_polygon(list(m)))))
}

# A lake can have several outer shorelines, each in pieces, and islands inside. Joining the edges
# themselves does not depend on the order or direction of the pieces.
relation_area <- function(element) {
  ways <- Filter(function(m) m$type == "way" && !is.null(m$geometry), element$members)
  inner <- vapply(ways, function(m) identical(m$role, "inner"), NA)
  if (length(ways) == 0 || all(inner)) return(NULL)
  outside <- enclosed_area(ways[!inner])
  islands <- if (any(inner)) enclosed_area(ways[inner])
  if (length(outside) > 0 && length(islands) > 0) {
    outside <- sf::st_difference(outside, islands)
  }
  outside
}

enclosed_area <- function(ways) {
  edges <- lines_sfc(lapply(ways, function(m) m$geometry))$lines
  if (length(edges) == 0) return(NULL)
  pieces <- only_polygons(sf::st_polygonize(sf::st_union(edges)))
  if (length(pieces) > 0) sf::st_union(sf::st_make_valid(pieces))
}

only_polygons <- function(x) {
  x <- x[!sf::st_is_empty(x)]
  if (length(x) == 0) return(x)
  if (all(sf::st_is(x, c("POLYGON", "MULTIPOLYGON")))) return(x)
  sf::st_collection_extract(x, "POLYGON")
}

# The sea ------------------------------------------------------------------------------------

coast_lines <- function(elements) {
  got <- lines_sfc(lapply(elements, function(e) e$geometry))
  if (!any(got$keep)) return(NULL)
  sf::st_sf(id = element_ids(elements)[got$keep], geometry = got$lines)
}

# Cuts the square along the coastline, and keeps the pieces on the coastline's right-hand side.
# OpenStreetMap always draws coastlines with the land on the left.
sea_from_coast <- function(coast, square) {
  edges <- sf::st_union(c(sf::st_boundary(square), coast))
  pieces <- only_polygons(sf::st_polygonize(edges))
  inside <- lengths(sf::st_within(sf::st_point_on_surface(pieces), square)) > 0
  pieces <- pieces[inside]

  segments <- coast_segments(coast)
  votes <- function(offset) {
    lengths(sf::st_intersects(pieces, beside(segments, offset, sf::st_crs(square))))
  }
  sea_votes <- votes(0.5)
  land_votes <- votes(-0.5)
  is_sea <- sea_votes > land_votes
  # A piece the coastline does not touch takes the side of the nearest stretch of coast
  for (i in which(sea_votes == land_votes)) {
    is_sea[i] <- on_sea_side(sf::st_point_on_surface(pieces[i]), segments)
  }
  if (any(is_sea)) sf::st_union(pieces[is_sea])
}

# Every straight stretch of coast: its middle, and the direction pointing right
coast_segments <- function(coast) {
  parts <- lapply(coast, function(line) {
    m <- unclass(line)
    n <- nrow(m)
    cbind(m[-n, 1:2, drop = FALSE], m[-1, 1:2, drop = FALSE])
  })
  s <- do.call(rbind, parts)
  dx <- s[, 3] - s[, 1]
  dy <- s[, 4] - s[, 2]
  len <- sqrt(dx^2 + dy^2)
  keep <- len > 0
  data.frame(
    x = ((s[, 1] + s[, 3]) / 2)[keep], y = ((s[, 2] + s[, 4]) / 2)[keep],
    right_x = (dy / len)[keep], right_y = (-dx / len)[keep]
  )
}

beside <- function(segments, offset, crs) {
  at <- data.frame(
    x = segments$x + offset * segments$right_x,
    y = segments$y + offset * segments$right_y
  )
  sf::st_as_sfc(sf::st_as_sf(at, coords = c("x", "y"), crs = crs))
}

on_sea_side <- function(point, segments) {
  p <- sf::st_coordinates(point)
  dx <- p[1, 1] - segments$x
  dy <- p[1, 2] - segments$y
  i <- which.min(dx^2 + dy^2)
  dx[i] * segments$right_x[i] + dy[i] * segments$right_y[i] > 0
}
