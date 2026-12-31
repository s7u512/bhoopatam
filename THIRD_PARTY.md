# Third-party components

Everything in this repository that is not our own work, with its licence and source. A new
dependency, theme, font, image, or piece of data is added here in the same change that adds it.

## Runtime dependencies

None yet, apart from R itself.

## Development tools

Not part of the package. `renv.lock` lists their exact versions, and those of the packages they
need.

| Component | Used for | Licence | Source |
|---|---|---|---|
| roxygen2 | Help pages | MIT | https://cran.r-project.org/package=roxygen2 |
| testthat | Tests | MIT | https://cran.r-project.org/package=testthat |
| pkgload | Loading the package while working on it | MIT | https://cran.r-project.org/package=pkgload |
| rcmdcheck | Running R's package check | MIT | https://cran.r-project.org/package=rcmdcheck |
| renv | Pinning versions; its `renv/activate.R` is committed here | MIT | https://cran.r-project.org/package=renv |

## Our own work

The logo in `design/logo/`, and its copy in `man/figures/`, are our own work. The tile, colours,
and sickle come from the logo of [WaveMaterial](https://github.com/s7u512/wavematerial), by the
same author.
