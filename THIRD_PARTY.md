# Third-party components

Everything in this repository that is not our own work, with its licence and source. A new
dependency, theme, font, image, or piece of data is added here in the same change that adds it.

## Runtime dependencies

Installed separately by R, along with the packages they need. None is copied into this repository.

| Component | Used for | Licence | Source |
|---|---|---|---|
| cli | Messages | MIT | https://cran.r-project.org/package=cli |
| curl | Downloading | MIT | https://cran.r-project.org/package=curl |
| jsonlite | Reading the servers' answers | MIT | https://cran.r-project.org/package=jsonlite |
| ragg | Previews and PNG files | MIT | https://cran.r-project.org/package=ragg |
| rlang | Checking arguments, and errors | MIT | https://cran.r-project.org/package=rlang |
| sf | Map shapes | GPL-2 or MIT | https://cran.r-project.org/package=sf |
| svglite | SVG files | GPL-2 or later | https://cran.r-project.org/package=svglite |
| systemfonts | Finding fonts, and the outlines of letters | MIT | https://cran.r-project.org/package=systemfonts |
| textshaping | Placing letters correctly in any script | MIT | https://cran.r-project.org/package=textshaping |

`sf` needs `s2`, which is under Apache-2.0. The Universal FOSS Exception covers it.

## Map data

| What | Where | Licence | Source |
|---|---|---|---|
| Map tiles of Kochi's harbour, with only the layers we read | `tests/testthat/data/tiles/` | Data: ODbL 1.0, © OpenStreetMap contributors. Layout: CC-BY-4.0, © OpenMapTiles.org | https://openfreemap.org |

The pictures in `man/figures/` are made with Bhoopatam from the same kind of data, and carry its credit.

## Names of countries

| What | Where | Licence | Source |
|---|---|---|---|
| Country names in many languages, and national languages, from Unicode's CLDR 49.1 | `inst/countries.rds` | Unicode-3.0, © Unicode, Inc. | https://github.com/unicode-org/cldr-json |

## Maps that are downloaded

The package downloads other map tiles from OpenFreeMap when it is used. They hold OpenStreetMap data
under the same licence, in the layout of [OpenMapTiles](https://openmaptiles.org), which is
under CC-BY-4.0 and asks to be credited too. That is why every poster must carry both names.

## Themes

`inst/COPYRIGHTS` has the full notices, and is installed with the package.

| Files in `inst/themes/` | Licence | Source |
|---|---|---|
| `blueprint`, `emerald`, `midnight_blue`, `neon_cyberpunk`, `terracotta` (all changed) | MIT, © 2026 Ankur Gupta | https://github.com/originalankur/maptoposter |
| `faded_film`, `mono_contrast`, `teal_orange` (our light theme, with a colour look applied) | The looks are CC0-1.0 | https://github.com/storytold/craft-libs, `crates/cms/src/lutfile.rs` |

The other four are our own work.

## Fonts

No fonts are included. They are found on the user's computer, or downloaded from Google Fonts when
asked for, each under its own licence.

## Development tools

Not part of the package. `renv.lock` lists their exact versions, and those of the packages they
need.

| Component | Used for | Licence | Source |
|---|---|---|---|
| roxygen2 | Help pages | MIT | https://cran.r-project.org/package=roxygen2 |
| testthat | Tests | MIT | https://cran.r-project.org/package=testthat |
| pkgload | Loading the package while working on it | MIT | https://cran.r-project.org/package=pkgload |
| rcmdcheck | Running R's package check | MIT | https://cran.r-project.org/package=rcmdcheck |
| withr | Tidying up after tests | MIT | https://cran.r-project.org/package=withr |
| r-lib/actions | The automatic checks on GitHub; `.github/workflows/check.yaml` is based on an example | CC0-1.0 | https://github.com/r-lib/actions |
| actions/checkout | Getting the files for those checks | MIT | https://github.com/actions/checkout |
| ImageMagick | Putting the pictures in the README together | ImageMagick | https://imagemagick.org |
| vectorcraft-cli | Building the logo | MIT and Apache-2.0, with parts under others | https://github.com/storytold/vectorcraft |
| renv | Pinning versions; its `renv/activate.R` is committed here | MIT | https://cran.r-project.org/package=renv |

## Our own work

The logo in `design/logo/`, and its copy in `man/figures/`, are our own work. The tile, colours,
and sickle come from the logo of [WaveMaterial](https://github.com/s7u512/wavematerial), by the
same author.
