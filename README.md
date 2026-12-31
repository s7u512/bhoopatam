# Bhoopatam <img src="man/figures/logo.svg" align="right" height="138" alt="Bhoopatam logo: a yellow map pin on a red tile, with a sickle cut out of it">

> Bhoopatam is under development and has not been released. The interface may change.

<img src="man/figures/cities.jpg" width="100%" alt="Ten posters, each titled in its own language: a large one of Thiruvananthapuram in Malayalam, and small ones of Bengaluru in Kannada, Addis Ababa in Amharic, Karachi in Urdu, Delhi in Hindi, Málaga in Spanish, Chennai in Tamil, São Paulo in Portuguese, Kazan in Tatar, and Chongqing in Chinese">

## Overview

Bhoopatam creates print-quality map posters of any place from
[OpenStreetMap](https://www.openstreetmap.org/copyright) data. Posters can show roads, the sea, inland
water, and parks, and can be titled in any language for which a name is available.

The package is heavily inspired by [maptoposter](https://github.com/originalankur/maptoposter) by Ankur
Gupta. The concept, the layout, and several themes come from maptoposter. Bhoopatam is an opinionated
take on it for R, with a different interface and many different design choices.

## Installation

Bhoopatam is not on CRAN. Install the development version from GitHub:

```r
# install.packages("pak")
pak::pak("s7u512/bhoopatam")
```

On GNU/Linux, the sf package requires system libraries, including GDAL, GEOS, and PROJ. See the
[sf installation guide](https://r-spatial.github.io/sf/#installing) for instructions.

## Quick start

<img src="man/figures/hyderabad.jpg" align="right" width="38%" alt="Poster of Hyderabad, titled in Telugu, with Hussain Sagar lake in the middle">

`make_poster()` creates a complete poster from the name of a place:

```r
library(bhoopatam)

make_poster("Hyderabad, India",
  water = TRUE, parks = TRUE
)
```

Use `language` to set the title and subtitle in another language, such as Telugu:

```r
make_poster("Hyderabad, India",
  water = TRUE, parks = TRUE, language = "te"
)
```

Map data is downloaded on first use and cached, so later calls are faster and work offline. For coastal
places, use `sea = TRUE` to include the sea.

## Usage

### Adjusting the view

`update_frame()` moves or zooms the last poster displayed. Distances are in metres, and repeated calls
are cumulative. `last_poster()` returns the current poster.

```r
update_frame(north = -2000)
update_frame(zoom = 1.5)
p <- last_poster()
```

### Adding layers

`make_poster()` is a shortcut for common posters. For more control, download a place with `fetch_place()`
and build the poster from layers, as in ggplot2:

```r
fort_kochi <- fetch_place("Fort Kochi", "Kochi", "India", distance = 4000)

p <- poster(fort_kochi) +
  layer_sea() +
  layer_water() +
  layer_roads() +
  layer_fade() +
  poster_title() +
  poster_subtitle()
```

### Themes

Bhoopatam includes twelve themes, five light and seven dark. `list_themes()` lists them, and
`theme_poster()` applies one. Custom themes can be defined in JSON; see `?theme_poster`.

```r
p + theme_poster("panchavarna")
```

<img src="man/figures/themes.jpg" width="100%" alt="The twelve themes, each on a map of Mumbai">

### Saving

`save_poster()` writes PNG, SVG, and PDF files. The default page size is 30 × 30 cm. Standard paper sizes
from A0 to A6 and custom sizes are also supported.

```r
save_poster(p, "fort-kochi.pdf", paper = "A3")
```

## Data sources

Map data is © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and is available
under the Open Database License. Map tiles are provided by [OpenFreeMap](https://openfreemap.org) and use
the [OpenMapTiles](https://openmaptiles.org) schema. Place names are looked up with
[Nominatim](https://nominatim.org), subject to its
[usage policy](https://operations.osmfoundation.org/policies/nominatim/). The required
[attribution](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) is included on every poster.

## Tested platforms

Bhoopatam has been tested on GNU/Linux. Windows and macOS have not been tested yet.

## Getting help

See the [FAQ](FAQ.md) for common questions and `?bhoopatam` for an overview of the documentation. Report
bugs and request features on the [issue tracker](https://github.com/s7u512/bhoopatam/issues).

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licence

GPL-2.0-only WITH Universal-FOSS-exception-1.0. See [`LICENSE`](LICENSE), and
[`THIRD_PARTY.md`](THIRD_PARTY.md) for third-party components.
