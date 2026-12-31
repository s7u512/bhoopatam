# bhoopatam <img src="man/figures/logo.svg" align="right" height="138" alt="bhoopatam logo: a yellow map pin on a red tile, with a sickle cut out of it">

bhoopatam (ഭൂപടം, Malayalam for "map") is an R package for making print-quality map
posters of any place, from [OpenStreetMap](https://www.openstreetmap.org) data. Titles can be set in any
script, and coastal cities are drawn with their sea, harbours, and backwaters.

> **Not ready yet.** bhoopatam can make and save posters, but it has not been released and may still
> change. The plan is in [`ROADMAP.md`](ROADMAP.md), and what is decided is in
> [`docs/decisions.md`](docs/decisions.md).

## Where the map comes from

- **The map** comes from [OpenFreeMap](https://openfreemap.org), a free service that runs on donations.
  It holds [OpenStreetMap](https://www.openstreetmap.org/copyright) data, in the layout of
  [OpenMapTiles](https://openmaptiles.org).
- **Places** are found by name with OpenStreetMap's [Nominatim](https://nominatim.org), which runs on
  donated servers. Please follow its
  [usage policy](https://operations.osmfoundation.org/policies/nominatim/), and do not use bhoopatam to
  look up long lists of places.

Every poster carries the credit that these licences require.

## Getting help

Found a problem, or have an idea? Please open an issue on the
[issues page](https://github.com/s7u512/bhoopatam/issues).

## Contributing

Contributions are welcome. Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) first.

## Licence

GPL-2.0-only WITH Universal-FOSS-exception-1.0. See [`LICENSE`](LICENSE), and
[`THIRD_PARTY.md`](THIRD_PARTY.md) for work that is not ours.

The idea comes from [maptoposter](https://github.com/originalankur/maptoposter) by Ankur Gupta.
bhoopatam is written from scratch in R.
