# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# The map is fetched and kept in fixed squares, 0.05 degrees wide, which is about 5 km. Maps that
# overlap share their squares, so moving or zooming a map only fetches the part that is new.
#
# A square is named by its row and column, counted from latitude 0 and longitude 0.

square_width <- 0.05 # degrees

# Pieces of lakes and parks reach this far into the next square, so that no gap is left between
# them when they are joined again. It is about a metre.
overlap <- 1e-5

# The squares that a map needs, as a data frame of rows and columns
squares_for <- function(lat, lon, distance) {
  # A little more than the page, because a square on the ground is not quite one in degrees
  page <- sf::st_bbox(sf::st_transform(place_square(lat, lon, distance, grow = 1.01), 4326))
  expand.grid(
    row = seq(floor(page[["ymin"]] / square_width), floor(page[["ymax"]] / square_width)),
    column = seq(floor(page[["xmin"]] / square_width), floor(page[["xmax"]] / square_width))
  )
}

square_boxes <- function(squares, grow = 0) {
  lapply(seq_len(nrow(squares)), function(i) {
    c(
      xmin = squares$column[i] * square_width - grow,
      ymin = squares$row[i] * square_width - grow,
      xmax = (squares$column[i] + 1) * square_width + grow,
      ymax = (squares$row[i] + 1) * square_width + grow
    )
  })
}

# Joins neighbouring squares into larger boxes, so the server is asked for a few large areas
# instead of many small ones
merged_boxes <- function(squares) {
  runs <- list()
  for (row in sort(unique(squares$row))) {
    columns <- sort(squares$column[squares$row == row])
    for (run in split(columns, cumsum(c(TRUE, diff(columns) > 1)))) {
      above <- which(vapply(runs, function(r) {
        r$to_row == row - 1 && r$from == min(run) && r$to == max(run)
      }, NA))
      if (length(above) == 1) {
        runs[[above]]$to_row <- row
      } else {
        runs[[length(runs) + 1]] <- list(row = row, to_row = row, from = min(run), to = max(run))
      }
    }
  }
  lapply(runs, function(r) {
    c(
      xmin = r$from * square_width, ymin = r$row * square_width,
      xmax = (r$to + 1) * square_width, ymax = (r$to_row + 1) * square_width
    )
  })
}

square_path <- function(layer, squares) {
  cache_dir("squares", layer, sprintf("%d_%d.rds", squares$row, squares$column))
}

# Shapes in degrees, cut up for each square. Lines are kept whole in every square they touch.
cut_into_squares <- function(shapes, squares) {
  if (is.null(shapes)) return(vector("list", nrow(squares)))
  is_area <- inherits(shapes, "sfc")
  boxes <- square_boxes(squares, grow = if (is_area) overlap else 0)
  areas <- do.call(c, lapply(boxes, function(b) sf::st_as_sfc(sf::st_bbox(b))))
  if (is_area) {
    parts <- sf::st_cast(sf::st_cast(shapes, "MULTIPOLYGON"), "POLYGON")
    touching <- sf::st_intersects(areas, parts)
    return(lapply(seq_along(touching), function(i) {
      if (length(touching[[i]]) == 0) return(NULL)
      piece <- only_polygons(sf::st_intersection(parts[touching[[i]]], areas[i]))
      if (length(piece) > 0) piece
    }))
  }
  touching <- sf::st_intersects(areas, sf::st_geometry(shapes))
  lapply(touching, function(rows) if (length(rows) > 0) shapes[rows, ])
}

# Puts the pieces from several squares together again
join_squares <- function(pieces) {
  pieces <- Filter(Negate(is.null), pieces)
  if (length(pieces) == 0) return(NULL)
  all <- do.call(if (inherits(pieces[[1]], "sf")) rbind else c, pieces)
  # A line that is in several squares is only needed once
  if (inherits(all, "sf")) return(all[!duplicated(all$id), ])
  only_polygons(sf::st_union(all))
}

# What is kept for each square: a list of list(value = ), with NULL for the squares that are missing
read_squares <- function(layer, squares) {
  kept <- lapply(square_path(layer, squares), cache_read)
  if (layer == "roads_driving") {
    missing <- which(vapply(kept, is.null, NA))
    for (i in missing) {
      all <- cache_read(square_path("roads_all", squares[i, ]))
      if (!is.null(all)) kept[[i]] <- list(value = only_driving(all$value))
    }
  }
  kept
}

# One layer of a map, in degrees. Only squares that are not kept yet are downloaded.
gather_layer <- function(layer, squares, refresh = FALSE) {
  kept <- if (refresh) vector("list", nrow(squares)) else read_squares(layer, squares)
  missing <- vapply(kept, is.null, NA)
  if (any(missing)) {
    overpass_url() # Stops here if no server is chosen, before saying that a download has begun
    label <- layer_labels[[layer]]
    if (all(missing)) {
      cli::cli_inform("Downloading the {label}. This can take a minute or two.")
    } else {
      share <- round(100 * mean(missing))
      cli::cli_inform("Downloading the new part of the {label}, about {share}% of the map.")
    }
    new <- squares[missing, ]
    shapes <- from_overpass(layer, fetch_overpass(layer, merged_boxes(new)))
    pieces <- cut_into_squares(shapes, new)
    paths <- square_path(layer, new)
    for (i in seq_along(pieces)) cache_write(pieces[[i]], paths[i])
    kept[missing] <- lapply(pieces, function(piece) list(value = piece))
  }
  list(shapes = join_squares(lapply(kept, function(k) k$value)), downloaded = any(missing))
}
