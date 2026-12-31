# a layer that must be downloaded stops with the fix, or is downloaded if allowed

    Code
      poster(kochi) + layer_sea()
    Condition
      Error:
      ! Kochi's map does not have the sea yet.
      i Add `sea = TRUE` to `fetch_place()`, or
      i use `poster(..., download = TRUE)`.
    Code
      poster(kochi) + layer_roads("all")
    Condition
      Error:
      ! Kochi's map does not have the roads and paths yet.
      i Add `roads = "all"` to `fetch_place()`, or
      i use `poster(..., download = TRUE)`.

# mistakes in pages and layers are explained

    Code
      poster("Kochi")
    Condition
      Error:
      ! `place` must be a downloaded place, and not its name.
      i Get one with `fetch_place()`.
    Code
      poster(place, paper = "A9")
    Condition
      Error in `page_size()`:
      ! `paper` must be one of "A0", "A1", "A2", "A3", "A4", "A5", or "A6", not "A9".
      i Did you mean "A0"?
    Code
      poster(place, paper = "A4", width = 20)
    Condition
      Error:
      ! Give `paper`, or `width` and `height`, not both.
    Code
      poster(place, width = 1)
    Condition
      Error:
      ! The page must be between 5 and 200 cm on each side.
    Code
      poster(place) + 1
    Condition
      Error:
      ! Only bhoopatam's own parts can be added to a poster.
      i These are the functions that start with `layer_` or `poster_`, and `theme_poster()`.
    Code
      layer_roads(width = 0)
    Condition
      Error:
      ! `width` must be a number above 0. 1 is the usual width.
    Code
      layer_fade(reach = 12)
    Condition
      Error:
      ! `reach` must be between 0 and 0.5, and `strength` between 0 and 1.

# make_poster() can fetch a place from its name, its coordinates, or both

    Code
      make_poster("Mumbai", "India")
    Condition
      Error:
      ! Give the place as one text.
      i Such as `make_poster("Mumbai, India")`.
    Code
      make_poster(c("Mumbai", "India"))
    Condition
      Error:
      ! `place` must be some text, such as "Kochi".

