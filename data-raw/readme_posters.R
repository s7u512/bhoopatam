# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Makes the posters in the README. Run it in the project's folder: Rscript data-raw/readme_posters.R
# It needs ImageMagick, to put them together. Give names to make only some of the three pictures:
# "cities", "hyderabad", and "themes".

suppressMessages(pkgload::load_all(".", quiet = TRUE))

# The first is the large one. The others are in three rows, with the light themes in the middle.
cities <- list(
  thiruvananthapuram = list("Thiruvananthapuram, India", "ml", "panchavarna"),

  bengaluru = list("Bengaluru, India", "kn", "bhoopatam_dark"),
  addis_ababa = list("Addis Ababa, Ethiopia", "am", "blueprint"),
  karachi = list("Karachi, Pakistan", "ur", "laterite"),

  delhi = list("Delhi, India", "hi", "bhoopatam_light"),
  # Moved south, to show the bay
  malaga = list("36.6950, -4.4300, M\u00e1laga, Spain", "es", "teal_orange"),
  chennai = list("Chennai, India", "ta", "terracotta"),

  sao_paulo = list("S\u00e3o Paulo, Brazil", "pt", "emerald"),
  kazan = list("Kazan, Russia", "tt", "midnight_blue"),
  # Its centre in OpenStreetMap is far from the city
  chongqing = list("29.5630, 106.5700, Chongqing, China", "zh", "neon_cyberpunk")
)

figure <- function(name) file.path("man", "figures", name)
magick <- function(...) system2("magick", c(...))
# The white lines are only wanted between the posters, and not around them
trim_edge <- c("-shave", "4x4", "+repage")

draw_city <- function(place, language, theme) {
  poster <- suppressWarnings(make_poster(
    place,
    sea = TRUE, water = TRUE, parks = TRUE, theme = theme,
    language = language
  ))
  # Urdu is written in the Nastaliq style. OpenStreetMap finds the division, and not the city.
  if (language == "ur") {
    nastaliq <- "Noto Nastaliq Urdu"
    poster <- poster + poster_title("\u06a9\u0631\u0627\u0686\u06cc", font = nastaliq) +
      poster_subtitle(language = "ur", font = nastaliq)
  }
  file <- tempfile(fileext = ".png")
  save_poster(poster, file, dpi = 150)
  file
}

wanted <- commandArgs(TRUE)
if (length(wanted) == 0) wanted <- c("cities", "hyderabad", "themes")

if ("cities" %in% wanted) {
  files <- vapply(cities, function(city) do.call(draw_city, city), "")
  grid <- tempfile(fileext = ".png")
  magick("montage", files[-1], "-tile", "3x3", "-geometry", "264x264+4+4", grid)
  # system2() uses a shell, so brackets need a backslash
  magick(
    "\\(", files[1], "-resize", "808x808", "-bordercolor", "white", "-border", "4", "\\)",
    "\\(", grid, "\\)", "+append", trim_edge, "-quality", "88", "-strip", figure("cities.jpg")
  )
}

if ("hyderabad" %in% wanted) {
  file <- draw_city("Hyderabad, India", "te", "bhoopatam_dark")
  magick(file, "-resize", "480x", "-quality", "88", "-strip", figure("hyderabad.jpg"))
}

# All the themes on one sheet, each with its name as the title
if ("themes" %in% wanted) {
  # The north of Mumbai has the sea, lakes, a large park, and every kind of road
  place <- fetch_place(19.130, 72.848, "Mumbai", "India", distance = 9000)
  sheets <- vapply(list_themes()$theme, function(theme) {
    file <- tempfile(fileext = ".png")
    poster <- make_poster(
      place,
      sea = TRUE, water = TRUE, parks = TRUE, theme = theme,
      title = theme, subtitle = NULL, coordinates = FALSE
    ) + poster_title(theme, caps = FALSE, size = 60)
    save_poster(poster, file, dpi = 100)
    file
  }, "")
  grid <- tempfile(fileext = ".png")
  magick("montage", sheets, "-tile", "4x3", "-geometry", "300x300+4+4", "-background", "white", grid)
  magick(grid, trim_edge, "-quality", "88", "-strip", figure("themes.jpg"))
}
