# Frequently asked questions

## Places

### How do I specify a place more precisely?

The first match is used, and its full address is displayed. Add a region or country to the name, or give
coordinates:

```r
make_poster("17.3850, 78.4867, Hyderabad, India")
```

### What area can a map cover?

From 500 m to 25 km from the centre. `make_poster()` uses 10 km when given a name. For other distances,
use `fetch_place()`:

```r
city <- fetch_place("Hyderabad", "India", distance = 20000)
make_poster(city, water = TRUE)
```

### Why does a harbour or backwater appear as land?

OpenStreetMap classifies most harbours and backwaters as inland water. Use `water = TRUE` as well as
`sea = TRUE`:

```r
make_poster("Kochi, India", sea = TRUE, water = TRUE)
```

### How do I correct an error in the map?

Edit the data on [OpenStreetMap](https://www.openstreetmap.org/fixthemap). Map tiles are updated about
once a week. Use `fetch_place()` with `refresh = TRUE` to download the new version.

## Adjusting the view

### Why does my saved poster show the old view?

`update_frame()` changes the last poster displayed, not a poster assigned to a variable. Assign the result
first:

```r
update_frame(north = -4000)
p <- last_poster()
save_poster(p, "poster.png")
```

### What is the difference between `update_frame()`, `poster_frame()`, and `update_poster()`?

- `update_frame()` is for interactive use.
- `poster_frame()` is added to a poster with `+`.
- `update_poster()` returns a modified copy, and can also change the page size or the place.

### How do I zoom out?

Use a value below 1. `update_frame(zoom = 0.5)` doubles the distance shown.

## Text and fonts

### How do I change the language?

Use `language` with a [language code](https://en.wikipedia.org/wiki/List_of_ISO_639_language_codes), such
as `"te"` for Telugu. To change a poster that already exists:

```r
last_poster() +
  poster_title(language = "te") +
  poster_subtitle(language = "te")
```

If a place has no name in that language, the available languages are listed. Any text can also be given as
the title.

### Can I use other fonts?

Yes. Give the name of a font, such as `font = "Gayathri"`. Installed fonts are used first, then
[Google Fonts](https://fonts.google.com).

## Themes and output

### How do I create a theme?

Define the colours in a JSON file and pass its path to `theme_poster()`. The format is described in
`?theme_poster`. Single colours can be changed by name:

```r
last_poster() + theme_poster("panchavarna", sea = "#0B1C36")
```

### Which format should I use for printing?

PDF is recommended, as it is sharp at any size. PNG files are 300 dpi by default.

```r
save_poster(last_poster(), "poster.pdf", paper = "A3")
```

### Can the attribution or the logo be removed?

No. The attribution is required by the data licences, and the logo is part of the design.

## Downloads

### Why is the first map slow?

The data has to be downloaded. This takes a few seconds for most places, and up to a few minutes for the
largest maps.

### Where is the data stored?

In the user cache directory, up to about 200 MB. See `cache_info()` and `cache_clear()`.

### What should I do if a server is busy or refuses the connection?

Wait, then run the same command again. Completed parts are not downloaded again.

### What information is sent?

- Place names or coordinates are sent to Nominatim.
- Requests for map tiles are sent to OpenFreeMap.
- Service addresses are read from GitHub.
- Fonts that are not installed are requested from Google Fonts.

Bhoopatam does not collect any data.

## About

### What does the name mean?

Bhoopatam (ഭൂപടം) is Malayalam for "map".

### Why is Overpass not used?

The main public Overpass server is intended for OpenStreetMap contributors, and its use by applications
such as this one is discouraged.
