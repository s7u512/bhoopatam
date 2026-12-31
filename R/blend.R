# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Where the sea and inland water meet, one colour fades into the other. It is made of plain shapes
# in steps, largest first, so it looks the same in every format.

blend_reach <- 3 # times the width of the opening
blend_max <- 1500 # metres
blend_steps <- 40

# Returns a list of list(shape, colour) to draw in order, over the sea and the water
blend_shapes <- function(sea, water, sea_colour, water_colour) {
  # Everything is in metres already. Without a projection to look up at each step, this is much
  # faster.
  sea <- sf::st_set_crs(sea, NA)
  water <- sf::st_set_crs(water, NA)
  openings <- find_openings(sea, water)
  if (length(openings) == 0) return(list())
  reach <- pmin(blend_reach * as.numeric(sf::st_length(openings)), blend_max)
  zone <- function(t) sf::st_union(sf::st_buffer(openings, t * reach))
  mix <- grDevices::colorRamp(c(sea_colour, water_colour), space = "Lab")
  ease <- function(t) t * t * (3 - 2 * t)

  zones <- lapply(rev(seq_len(blend_steps)) / blend_steps, function(t) list(t = t, area = zone(t)))
  one_side <- function(shape, towards) {
    lapply(zones, function(z) {
      # Each step lies inside the one before, so there is less and less left to cut
      shape <<- reached_from(sf::st_intersection(shape, z$area), openings)
      list(
        shape = shape,
        colour = grDevices::rgb(mix(0.5 + towards * 0.5 * ease(z$t)), maxColorValue = 255)
      )
    })
  }
  steps <- c(one_side(sea, -1), one_side(water, 1))
  Filter(function(s) length(s$shape) > 0, steps)
}

# The lines where the two touch. The sea and lakes are built separately, so allow a small gap, and
# leave out places where a pond only just brushes the coast.
find_openings <- function(sea, water, gap = 2, shortest = 30) {
  edge <- sf::st_boundary(sea)
  # Only the water along the coast matters here, and there is little of it
  water <- only_polygons(sf::st_intersection(water, sf::st_buffer(edge, 10 * gap)))
  if (length(water) == 0) return(edge[0])
  shared <- sf::st_intersection(edge, sf::st_buffer(water, gap))
  shared <- shared[sf::st_dimension(shared) %in% 1]
  if (length(shared) == 0) return(shared)
  lines <- sf::st_union(shared)
  if (sf::st_is(lines, "GEOMETRYCOLLECTION")) {
    lines <- sf::st_collection_extract(lines, "LINESTRING")
  }
  if (any(sf::st_is(lines, "MULTILINESTRING"))) lines <- sf::st_line_merge(sf::st_union(lines))
  lines <- sf::st_cast(lines, "LINESTRING")
  lines[as.numeric(sf::st_length(lines)) >= shortest]
}

# Only the part of the shape that can be reached from the openings without crossing land
reached_from <- function(shape, openings) {
  shape <- only_polygons(sf::st_make_valid(shape))
  if (length(shape) == 0) return(shape)
  parts <- sf::st_cast(sf::st_cast(shape, "MULTIPOLYGON"), "POLYGON")
  parts <- parts[lengths(sf::st_is_within_distance(parts, openings, 5)) > 0]
  if (length(parts) > 0) sf::st_union(parts) else parts
}
