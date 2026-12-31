# Architecture

How bhoopatam fits together.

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
| `R/http.R` | Every request to a map server, with polite retries and clear errors |
| `R/overpass.R` | What to ask OpenStreetMap's Overpass server for, for each layer |
| `R/shapes.R` | Turning the answers into roads, lakes, parks, and the sea |
| `R/squares.R` | Which squares a map needs, cutting shapes up for them, and joining them again |
| `R/cache.R` | Saving and removing downloaded data; `cache_info()` and `cache_clear()` |
| `R/move-place.R` | `move_place()`, and working out a new frame |
| `R/poster.R` | `poster()`, page sizes, adding parts with `+`, and the preview |
| `R/layers.R` | The `layer_*()` functions, and fetching a layer that is missing |
| `R/blend.R` | Fading the sea into inland water |
| `R/draw.R` | Drawing the finished poster in the right order, with the credit and the stamp |
| `R/fonts.R` | Finding fonts on the computer, then on Google Fonts, with the right letters |
| `R/text.R` | `poster_title()` and `poster_subtitle()`, and turning text into outlines |
| `R/theme.R` | Reading and checking theme files; `theme_poster()` and `list_themes()` |
| `R/update-poster.R` | `update_poster()` |
| `R/save.R` | `save_poster()` |
| `R/make-poster.R` | `make_poster()` |
| `R/checks.R` | Checking arguments, with messages that name the mistake |

## How the map is kept

Shapes are kept in degrees, in fixed squares of 0.05 degrees. `from_overpass()` turns an answer into
shapes, `cut_into_squares()` divides them, `join_squares()` puts them together, and `onto_map()` moves
them to metres around the centre of the map.

- Roads and coastlines are kept whole in every square they touch, and used once.
- Lakes and parks are cut at the edges, with an overlap of about a metre, so no gaps appear.
- The sea is not kept. It is built from the coastline for each map.

## Known traps

- If a font lacks a letter, `textshaping` quietly takes it from some other font, in any weight. So
  every line of text is checked for letters from other fonts first.
- `sf` looks up the map projection again at every step. Dropping it where everything is already in
  metres made the blend about twenty times faster.
- `osmdata` puts every ring of a lake into one shape, even with several outer shorelines. Repairing
  that shape fills in the islands. Shapes are therefore built from the edges themselves.
- Overpass can answer "200 OK" after running out of time, with only a remark inside. That counts
  as a failure.
- A busy server can accept a request and then say nothing for minutes. That is not a problem with
  the user's connection.
- An inland place has no coastline. That is normal, not an error.
