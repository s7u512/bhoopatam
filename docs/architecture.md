# Architecture

How Bhoopatam fits together.

## The path from place to file

```text
fetch_place()  ->  poster()  ->  + layers, text, theme  ->  save_poster()
     |                |                                         |
 finds the place   holds a description of              draws everything once,
 and downloads     the poster; nothing is              in a fixed order, at the
 or reuses data    drawn yet                           exact page size
```

`make_poster()` is a shortcut for the middle part.

## Principles

1. **Describe first, draw last.** Adding a layer only records what is wanted. That is how the
   drawing order stays fixed, and how the sea and inland water can blend.
2. **The network is in one place.** Only the fetching code goes online, except for Google Fonts.
3. **Map handling is in one place.** Only a few files use `sf`, so it could be replaced.
4. **One drawing for every format.** Text, the blend, and the stamp are plain shapes, so PNG, SVG,
   and PDF match.

## Files

| File | Job |
|---|---|
| `R/fetch-place.R` | `fetch_place()`, and what a fetched place is |
| `R/places.R` | Finding a place by name, with its names in other languages |
| `R/services.R` | The addresses of the services, from `services.json` in the repository |
| `R/http.R` | Every request to a map server, with polite retries and clear errors |
| `R/tiles.R` | Which tiles a map needs, downloading them, and reading the layers in them |
| `R/shapes.R` | Joining the tiles into roads, lakes, parks, and the sea, in metres |
| `R/cache.R` | Saving and removing downloaded data; `cache_info()` and `cache_clear()` |
| `R/update-frame.R` | `update_frame()`, `poster_frame()`, `last_poster()`, and working out a new frame |
| `R/poster.R` | `poster()`, page sizes, adding parts with `+`, and the preview |
| `R/layers.R` | The `layer_*()` functions, and saying when a map has nothing for a layer |
| `R/blend.R` | Fading the sea into inland water |
| `R/draw.R` | Drawing the finished poster in the right order, with the credit and the stamp |
| `R/fonts.R` | Finding fonts on the computer, then on Google Fonts, with the right letters |
| `R/text.R` | `poster_title()` and `poster_subtitle()`, and turning text into outlines |
| `R/theme.R` | Reading and checking theme files; `theme_poster()` and `list_themes()` |
| `R/update-poster.R` | `update_poster()` |
| `R/save.R` | `save_poster()` |
| `R/make-poster.R` | `make_poster()` |
| `R/checks.R` | Checking arguments, with messages that name the mistake |

The scripts in `data-raw/` make what is not written by hand: the names of countries, the map tiles for the
tests, and the pictures in the README.

## How the map is kept

The map comes in tiles from a fixed worldwide grid. `gather_tiles()` downloads those that are missing,
`read_tile()` turns each into shapes, which are kept in Web Mercator metres, and `onto_map()` joins them
and moves them to metres around the centre of the map.

- Roads are cut at the edges of the tiles.
- Lakes, parks, and the sea overlap by a metre, so no gaps appear when they are joined.

## Known traps

- If a font lacks a letter, `textshaping` quietly takes it from some other font, in any weight. So
  every line of text is checked for letters from other fonts first.
- `sf` looks up the map projection again at every step. Dropping it where everything is already in
  metres made the blend about twenty times faster.
- `sf::st_cast()` can keep only the first part of a road when single and many-part lines are mixed. That
  lost 158 km of Kochi's streets in a trial, so `single_lines()` splits them by hand.
- `rbind()` on `sf` objects gets much slower with every piece. For the roads of a 25 km map it took 48
  seconds, and `join_roads()` takes 0.2.
- Nature reserves are in the tiles' `park` layer, but parks are in `landcover`.
- GDAL warns about every driver that is missing a library, even if it has nothing to do with maps.
- A busy server can accept a request and then say nothing. That is not a problem with the user's
  connection, so it is reported as the server's trouble.
- An inland place has no coastline. That is normal, not an error.
