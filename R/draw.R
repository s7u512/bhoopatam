# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Drawing a finished poster on the current graphics device, which must be the size of the page.

# Always in this order, whatever order the layers were added in. Text comes after all of them.
draw_order <- c("parks", "water", "sea", "roads", "fade")

draw_poster <- function(poster) {
  grid::grid.newpage()
  grid::grid.rect(gp = grid::gpar(fill = poster$theme$bg, col = NA))
  grid::pushViewport(map_viewport(poster))
  for (kind in intersect(draw_order, names(poster$layers))) {
    draw_layer(poster$layers[[kind]], poster)
  }
  grid::popViewport()
  draw_texts(poster)
  draw_credit(poster)
  draw_stamp(poster)
}

# From the centre to the edges of the page, in metres on the ground: sideways, then upwards. The
# longer side shows the full distance.
half_page <- function(poster) {
  poster$place$distance * c(poster$width, poster$height) / max(poster$width, poster$height)
}

map_viewport <- function(poster) {
  half <- half_page(poster)
  grid::viewport(xscale = c(-1, 1) * half[1], yscale = c(-1, 1) * half[2], clip = "on")
}

short_side <- function(poster) min(poster$width, poster$height)

draw_layer <- function(layer, poster) {
  theme <- poster$theme
  shapes <- poster$place$layers
  switch(layer$kind,
    parks = draw_shape(shapes$parks, theme$parks),
    water = draw_shape(shapes$water, theme$water),
    sea = {
      draw_shape(shapes$sea, theme$sea)
      with_water <- "water" %in% names(poster$layers)
      if (!with_water && !is.null(shapes$sea)) mention_harbours(poster$place$name)
      if (with_water && layer$blend && !is.null(shapes$sea) && !is.null(shapes$water)) {
        for (s in blend_shapes(shapes$sea, shapes$water, theme$sea, theme$water)) {
          draw_shape(s$shape, s$colour)
        }
      }
    },
    roads = draw_roads(shapes$roads, layer, poster),
    fade = draw_fade(layer, poster)
  )
}

mention_harbours <- function(name) {
  cli::cli_inform(
    c("i" = "Harbours and backwaters may look like land. Add {.fn layer_water} to show them."),
    .frequency = "once",
    .frequency_id = paste0("bhoopatam_harbours_", name)
  )
}

# Shapes with holes, such as lakes with islands
draw_shape <- function(shape, colour) {
  if (length(shape) == 0) return(invisible())
  m <- sf::st_coordinates(shape)
  rings <- m[, -(1:2), drop = FALSE]
  grid::grid.path(
    m[, "X"], m[, "Y"],
    default.units = "native",
    id = runs(rings),
    pathId = runs(rings[, -1, drop = FALSE]),
    rule = "evenodd",
    gp = grid::gpar(fill = colour, col = NA)
  )
}

# Numbers each run of equal rows: 1, 1, 1, 2, 2, 3, ...
runs <- function(m) {
  if (nrow(m) == 0 || ncol(m) == 0) return(rep(1L, nrow(m)))
  changed <- rowSums(m[-1, , drop = FALSE] != m[-nrow(m), , drop = FALSE]) > 0
  cumsum(c(TRUE, changed))
}

# Roads --------------------------------------------------------------------------------------

# In mm, on a page whose shorter side is 30 cm, for a map that reaches 10 km
road_widths <- c(
  path = 0.105, residential = 0.14, tertiary = 0.21,
  secondary = 0.28, primary = 0.35, motorway = 0.42
)

# Thinner when the map covers more ground, thicker close up, but never more than twice as thick
distance_factor <- function(distance) min(sqrt(10000 / distance), 2)

draw_roads <- function(roads, layer, poster) {
  if (is.null(roads)) return(invisible())
  if (identical(layer$roads, "driving")) roads <- only_driving(roads)
  factor <- layer$width * distance_factor(poster$place$distance) * short_side(poster) / 30
  # Small roads first, so big ones run over them
  for (class in names(road_widths)) {
    draw_lines(
      roads$geometry[roads$class == class],
      colour = poster$theme[[paste0("road_", class)]],
      mm = road_widths[[class]] * factor,
      half = half_page(poster)
    )
  }
}

draw_lines <- function(lines, colour, mm, half) {
  if (length(lines) == 0) return(invisible())
  m <- sf::st_coordinates(lines)
  id <- m[, "L1"]
  # Leave out lines that are off the page altogether, so files do not carry them
  outside <- function(v, limit) {
    low <- tapply(v, id, min)
    high <- tapply(v, id, max)
    high < -limit | low > limit
  }
  seen <- !(outside(m[, "X"], half[1]) | outside(m[, "Y"], half[2]))
  m <- m[seen[as.character(id)], , drop = FALSE]
  if (nrow(m) == 0) return(invisible())
  grid::grid.polyline(
    m[, "X"], m[, "Y"],
    id = m[, "L1"], default.units = "native",
    # R's line width of 1 is 1/96 of an inch
    gp = grid::gpar(col = colour, lwd = mm / 25.4 * 96, lineend = "round", linejoin = "round")
  )
}

# The fade, the credit, and the stamp ----------------------------------------------------------

# The map fades by the same distance from all four edges, whatever the shape of the page. In the
# corners two of them add up, which makes them rounder and stronger.
draw_fade <- function(layer, poster) {
  reach <- layer$reach * short_side(poster)
  if (reach == 0 || layer$strength == 0) return(invisible())
  # Eased at both ends, so it has no visible start
  t <- seq(0, 1, length.out = 33)
  alpha <- layer$strength * (1 - t * t * (3 - 2 * t))
  colours <- vapply(alpha, function(a) grDevices::adjustcolor(poster$theme$fade, a), "")
  # From the edge, inwards
  fade_from <- function(x, y, width, height, x1 = 0.5, x2 = 0.5, y1 = 0.5, y2 = 0.5) {
    grid::grid.rect(
      x, y, width, height,
      default.units = "cm", just = c("left", "bottom"),
      gp = grid::gpar(col = NA, fill = grid::linearGradient(
        colours, stops = t, x1 = x1, x2 = x2, y1 = y1, y2 = y2
      ))
    )
  }
  fade_from(0, 0, reach, poster$height, x1 = 0, x2 = 1)
  fade_from(poster$width - reach, 0, reach, poster$height, x1 = 1, x2 = 0)
  fade_from(0, 0, poster$width, reach, y1 = 0, y2 = 1)
  fade_from(0, poster$height - reach, poster$width, reach, y1 = 1, y2 = 0)
}

# The stamp sits in the bottom right corner, with the credit to its left. As shares of the shorter
# side:
corner_gap <- 0.02
stamp_size <- 0.024
stamp_gap <- 0.008 # between the two

# Two lines, which together are as high as the stamp
draw_credit <- function(poster) {
  side <- short_side(poster)
  # For print, OpenStreetMap asks for this address in full, and OpenMapTiles for its own
  words <- c(
    "\u00a9 OpenMapTiles.org \u00a9 OpenStreetMap contributors", "openstreetmap.org/copyright"
  )
  lines <- lapply(words, text_outline, font = small_text_font(), size = 8 * side / 30)
  bottom <- corner_gap * side
  heights <- c(
    # The top of the letters is just under the top of the stamp, and their tails end at its bottom
    bottom + stamp_size * side - max(lines[[1]]$y) * cm_per_point,
    bottom - min(lines[[2]]$y) * cm_per_point
  )
  for (i in 1:2) {
    draw_outline(
      lines[[i]],
      x = poster$width - (corner_gap + stamp_size + stamp_gap) * side, y = heights[i],
      readable_ink(poster$theme), alpha = small_text_strength, at = 1, halo = text_halo(poster)
    )
  }
}

# The logo in one colour: a solid square, with a pin cut out of it, and a solid sickle in the pin
draw_stamp <- function(poster) {
  size <- stamp_size * short_side(poster)
  gap <- corner_gap * short_side(poster)
  outline <- stamp_outline()
  grid::grid.path(
    x = grid::unit(poster$width - gap - size + outline$x * size, "cm"),
    y = grid::unit(gap + size - outline$y * size, "cm"),
    id = outline$id, rule = "evenodd",
    gp = grid::gpar(fill = readable_ink(poster$theme), col = NA, alpha = 0.6)
  )
}

# The stamp's corners, from 0 to 1. Its file only uses the commands M, L, C, and Z.
stamp_outline <- function(steps = 12) {
  file <- system.file("logo-stamp.svg", package = "bhoopatam", mustWork = TRUE)
  svg <- paste(readLines(file, warn = FALSE), collapse = " ")
  path <- sub(".* d=\"([^\"]+)\".*", "\\1", svg)
  tokens <- regmatches(path, gregexpr("[MLCZ]|-?[0-9.]+", path))[[1]]
  points <- list()
  shape <- 0L
  at <- c(0, 0)
  i <- 1
  take <- function(n) {
    values <- as.numeric(tokens[i + seq_len(n) - 1])
    i <<- i + n
    values
  }
  command <- ""
  while (i <= length(tokens)) {
    if (tokens[i] %in% c("M", "L", "C", "Z")) {
      command <- tokens[i]
      i <- i + 1
      if (command == "M") shape <- shape + 1L
      if (command == "Z") next
    }
    if (command == "C") {
      v <- take(6)
      t <- seq_len(steps) / steps
      p <- outer((1 - t)^3, at) + outer(3 * (1 - t)^2 * t, v[1:2]) +
        outer(3 * (1 - t) * t^2, v[3:4]) + outer(t^3, v[5:6])
    } else {
      p <- matrix(take(2), 1)
    }
    at <- p[nrow(p), ]
    points[[length(points) + 1]] <- data.frame(x = p[, 1] / 256, y = p[, 2] / 256, id = shape)
  }
  do.call(rbind, points)
}
