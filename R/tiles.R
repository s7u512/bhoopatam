# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# The map comes in tiles: squares in a fixed worldwide grid, about 2.4 km wide at the equator and
# narrower towards the poles. One tile holds every layer. Maps that overlap share their tiles, so
# moving or zooming a map only fetches the part that is new.
#
# The tiles are ready-made files from OpenFreeMap, in the OpenMapTiles layout.

tile_zoom <- 14 # the most detailed there is, to about half a metre

# OpenFreeMap's terms allow 3,000 tiles and 50 MB in one download (https://openfreemap.org/tos/). The
# size is only known once a tile has arrived, so this leaves room for the last one.
most_tiles <- 3000
most_bytes <- 48e6

# Tiles are drawn in Web Mercator metres, on a square world this wide
world_width <- 2 * pi * 6378137
tile_width <- world_width / 2^tile_zoom

# Pieces of lakes and parks reach this many metres into the next tile, so that no gap is left between
# them when they are joined again.
overlap <- 1

# The tiles that a map needs, as a data frame of columns (x) and rows (y)
tiles_for <- function(lat, lon, distance) {
  # A little more than the page, because its sides are not quite parallel to the grid
  page <- sf::st_bbox(sf::st_transform(place_square(lat, lon, distance, grow = 1.01), 3857))
  column <- function(x) floor((x + world_width / 2) / tile_width)
  row <- function(y) floor((world_width / 2 - y) / tile_width)
  x <- column(page[c("xmin", "xmax")])
  y <- row(page[c("ymax", "ymin")])
  count <- (x[2] - x[1] + 1) * (y[2] - y[1] + 1)
  if (!isTRUE(count <= most_tiles)) {
    cli::cli_abort(
      c(
        "This map is too large to download.",
        "i" = "Close to the poles, or where the date changes, only small maps are possible.",
        "i" = "Try a smaller {.arg distance}."
      ),
      class = "bhoopatam_error",
      call = NULL
    )
  }
  expand.grid(x = seq(x[1], x[2]), y = seq(y[1], y[2]))
}

tile_box <- function(x, y, grow = 0) {
  left <- x * tile_width - world_width / 2
  top <- world_width / 2 - y * tile_width
  corners <- c(
    xmin = left - grow, ymin = top - tile_width - grow, xmax = left + tile_width + grow,
    ymax = top + grow
  )
  sf::st_as_sfc(sf::st_bbox(corners))
}

tile_path <- function(tiles) cache_dir("tiles", sprintf("%d_%d.rds", tiles$x, tiles$y))

# Downloading --------------------------------------------------------------------------------

tiles_url <- function() {
  chosen_server("bhoopatam.tiles_url", "BHOOPATAM_TILES_URL") %||% our_service("tiles")
}

# The address of a tile, with {z}, {x}, and {y} to fill in. It changes with every new edition of the
# map, so the server is asked for it.
tile_address <- function(url) {
  if (grepl("{z}", url, fixed = TRUE)) return(url)
  address <- function(content) {
    tryCatch(jsonlite::fromJSON(as_text(content))$tiles[[1]], error = function(e) NULL)
  }
  answer <- request_politely(url, what = "map", failed = function(content) {
    if (!rlang::is_string(address(content))) "Its answer did not say where the map is"
  })
  address(answer)
}

fetch_tile <- function(address, x, y) {
  for (part in list(c("{z}", tile_zoom), c("{x}", x), c("{y}", y))) {
    address <- sub(part[1], part[2], address, fixed = TRUE)
  }
  request_politely(address, what = "map", failed = function(content) {
    # An empty tile is fine: nothing is there. Any other starts with the mark of a layer.
    if (length(content) > 0 && content[1] != as.raw(0x1a)) "Its answer was not map data"
  })
}

# The tiles of a map, as a list of what read_tile() returns. Only those that are not kept yet are
# downloaded, one at a time, and each is kept as soon as it arrives.
gather_tiles <- function(tiles, refresh = FALSE) {
  paths <- tile_path(tiles)
  kept <- if (refresh) vector("list", length(paths)) else lapply(paths, cache_read)
  missing <- which(vapply(kept, is.null, NA))
  if (length(missing) > 0) {
    url <- tiles_url()
    check_tile_reader()
    if (length(missing) == length(paths)) {
      cli::cli_inform("Downloading the map.")
    } else {
      share <- max(1, round(100 * length(missing) / length(paths)))
      cli::cli_inform("Downloading the new part of the map, about {share}% of it.")
    }
    done <- 0
    rlang::try_fetch(
      {
        address <- tile_address(url)
        bytes <- 0
        for (i in missing) {
          if (bytes > most_bytes) abort_enough()
          content <- fetch_tile(address, tiles$x[i], tiles$y[i])
          bytes <- bytes + attr(content, "sent")
          kept[[i]] <- list(value = read_tile(content, tiles$x[i], tiles$y[i]))
          cache_write(kept[[i]]$value, paths[i])
          done <- done + 1
        }
      },
      bhoopatam_error = function(cnd) {
        abort_incomplete(length(paths) - length(missing) + done, length(paths), cnd)
      }
    )
  }
  lapply(kept, function(k) k$value)
}

abort_enough <- function() {
  cli::cli_abort(
    "This is as much as the map server allows in one download.",
    class = "bhoopatam_error",
    call = NULL
  )
}

abort_incomplete <- function(done, all, cnd) {
  again <- if (inherits(cnd, "bhoopatam_error_refused")) {
    "When the server lets you in again, the same command fetches only what is missing."
  } else {
    "Run the same command again to fetch only what is missing."
  }
  cli::cli_abort(
    c("The map is not complete. {done} of its {all} parts {?is/are} here.", "i" = again),
    class = c("bhoopatam_error_incomplete", "bhoopatam_error"),
    parent = cnd,
    call = NULL
  )
}

# Reading ------------------------------------------------------------------------------------

check_tile_reader <- function() {
  # GDAL warns about drivers that are missing a library, even if they have nothing to do with maps
  drivers <- suppressWarnings(sf::st_drivers("vector")$name)
  if ("MVT" %in% drivers) return(invisible())
  cli::cli_abort(
    c(
      "Your copy of {.pkg sf} cannot read map tiles.",
      "i" = "It was built with a GDAL library that has no {.val MVT} driver."
    ),
    class = "bhoopatam_error",
    call = NULL
  )
}

# One tile as a list of roads, sea, water, and parks, in Web Mercator metres. A layer with nothing in
# it is NULL.
read_tile <- function(content, x, y) {
  if (length(content) == 0) return(list())
  file <- tempfile(fileext = ".mvt")
  on.exit(unlink(file))
  writeBin(as.vector(content), file)
  there <- sf::st_layers(file)$name

  read <- function(layer) {
    if (!layer %in% there) return(NULL)
    options <- c(paste0("Z=", tile_zoom), paste0("X=", x), paste0("Y=", y), "CLIP=NO")
    # sf prints notes about the file that mean nothing to the user
    utils::capture.output(
      got <- suppressWarnings(sf::st_read(file, layer, options = options, quiet = TRUE))
    )
    if (nrow(got) == 0) return(NULL)
    text <- function(name) if (is.null(got[[name]])) rep("", nrow(got)) else as.character(got[[name]])
    # Without a projection, sf treats the shapes as a flat drawing, which is much faster
    shapes <- sf::st_set_crs(sf::st_geometry(got), NA)
    list(class = text("class"), subclass = text("subclass"), shapes = shapes)
  }

  water <- read("water")
  parks <- list(green_areas(read("landcover")), reserves(read("park")))
  areas <- function(shapes) cut_areas(shapes, tile_box(x, y, grow = overlap))
  list(
    roads = cut_roads(read("transportation"), tile_box(x, y)),
    sea = areas(water$shapes[water$class == "ocean"]),
    water = areas(water$shapes[!water$class %in% c("ocean", "swimming_pool")]),
    parks = areas(do.call(c, Filter(Negate(is.null), parks)))
  )
}

green_areas <- function(cover) {
  green <- c("park", "garden", "golf_course", "grass", "recreation_ground")
  cover$shapes[cover$class == "wood" | cover$subclass %in% green]
}

reserves <- function(parks) parks$shapes[parks$class == "nature_reserve"]

cut_areas <- function(shapes, box) {
  if (length(shapes) == 0) return(NULL)
  shapes <- only_polygons(sf::st_make_valid(shapes))
  if (length(shapes) == 0) return(NULL)
  pieces <- only_polygons(sf::st_intersection(shapes, box))
  if (length(pieces) > 0) pieces
}

cut_roads <- function(roads, box) {
  if (is.null(roads)) return(NULL)
  class <- road_class(roads$class, roads$subclass)
  # Some squares and platforms are drawn as areas
  keep <- !is.na(class) & sf::st_dimension(roads$shapes) == 1
  if (!any(keep)) return(NULL)
  lines <- sf::st_sf(class = class[keep], geometry = roads$shapes[keep])
  sf::st_agr(lines) <- "constant"
  single_lines(sf::st_intersection(lines, box))
}

# One row for each line, or NULL if there is none. sf::st_cast() would keep only the first part of some.
single_lines <- function(x) {
  lines_in <- function(shape) {
    if (inherits(shape, "LINESTRING")) return(list(shape))
    if (inherits(shape, "MULTILINESTRING")) return(lapply(unclass(shape), sf::st_linestring))
    if (inherits(shape, "GEOMETRYCOLLECTION")) {
      return(unlist(lapply(unclass(shape), lines_in), recursive = FALSE))
    }
    list() # a point, where a road only touches the edge
  }
  parts <- lapply(sf::st_geometry(x), lines_in)
  if (sum(lengths(parts)) == 0) return(NULL)
  sf::st_sf(
    class = rep(x$class, lengths(parts)),
    geometry = sf::st_sfc(unlist(parts, recursive = FALSE))
  )
}
