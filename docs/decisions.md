# Decisions

What is decided for Bhoopatam 0.1.0, with a short reason for each. Anything not listed is open:
propose it in an issue before building it. Ideas for later are in [`ROADMAP.md`](../ROADMAP.md).

## Scope

- **An R package, hosted on GitHub.** It meets CRAN's standards but is not submitted there.
- **`sf` handles the map data.** It is heavy to install, but writing our own handling for lakes
  with islands would be slower and less reliable.
- **Map data comes from [OpenFreeMap](https://openfreemap.org)**, as ready-made vector tiles of
  OpenStreetMap data. They are plain files, so the server has little to do: Kochi takes about five
  seconds, where a search on an Overpass server took minutes or failed. It needs no key, and
  [its terms](https://openfreemap.org/tos/) let an app's users download up to 3,000 tiles and 50 MB at
  a time. For Kochi, Bengaluru, and Delhi, roads and water match the Overpass
  maps almost exactly.
- **No vignette yet.** The README, the FAQ, and the help pages cover the same ground, and packages from
  GitHub are often installed without their vignettes. It is in the roadmap.
- **Not planned:** a web interface, a documentation website, or `NEWS.md`.

## Using it

- **Two ways in.** Layers added with `+`, as in ggplot2, and `make_poster()` for everything in one
  call. Both give the same poster. `make_poster()` also takes a name or coordinates as one text, and
  fetches the place with the usual settings. Anything more needs `fetch_place()`.
- **`+` changes the design, and `update_poster()` changes what it shows**: the frame, the page, or
  the place. A design can be used for another place, and its title follows.
- **`update_frame()` is for finding the right view by hand.** It moves or zooms the last poster
  shown, and each call goes on from the one before. `last_poster()` keeps the result, as
  `last_plot()` does in ggplot2. No variable changes behind the user's back, so `update_poster()`
  returns a new poster, as R functions do. `poster_frame()` does the same as a part to add with `+`.
  `zoom` is compared with now: `2` is twice as close.
- **`poster()` starts empty**, as `ggplot()` does.
- **Posters are drawn with `grid`**, R's own graphics system, which ggplot2 is built on. The `+`
  feels the same, with one large dependency less.
- **Layers are drawn in a fixed order**, whatever order they are added in: parks, inland water,
  sea, roads, fade, text. Otherwise the sea could cover bridges.
- **Roads only, by default.** The sea, inland water, and parks are each switched on separately.
- **`roads` is `"driving"` or `"all"`**, which adds footpaths and lanes.

## Fetching

- **Any place, not only cities.** Its name can have several parts, such as `"Fort Kochi", "Kochi",
  "India"`. For a place much larger than a map, such as a state, a note says that only its centre is
  shown.
- **`fetch_place()` covers 10 km by default and 25 km at most**, from the centre to the farther
  page edges. It fetches a square, so any page shape fits without a new download.
- **Several places with the same name:** take OpenStreetMap's first match and show its full address.
  Anyone who wants another place can add to the name, or give coordinates.
- **Coordinates can come first**, as map websites give them: `fetch_place(18.9277, 72.8342, "Mumbai")`.
  Without a name, the town or city there is looked up. If the centre is more than 50 km from the
  named place, a warning says so, which also catches swapped numbers.
- **`fetch_place()` is about where, and the poster about what to show.** Every download has all the
  layers, because each tile does. So there is nothing to choose when fetching, and any layer can be
  added later.
- **Every tile is saved as it arrives.** If the download stops, the call stops and says how much is
  there, and the next call fetches only what is missing. Part of a map is never shown as the whole.
- **Requests for maps and places say who sent them:** the package's name, version, and GitHub address,
  as the servers' rules ask. Nothing about the user is sent, apart from the place they asked for. Fonts
  are fetched by `systemfonts`, which is only given the name of the font.
- **Places are found with Nominatim, by its rules.** Its
  [usage policy](https://operations.osmfoundation.org/policies/nominatim/) asks for at most one
  request a second, answers that are kept, and a way to change to another service without an update.
  Bhoopatam waits between lookups, keeps every answer, and reads the address from
  `options(bhoopatam.nominatim_url = )` or `BHOOPATAM_NOMINATIM_URL`.
- **We can move everyone to another service.** Nominatim may ask us to stop, and OpenFreeMap could
  close. So the package reads both addresses from `services.json` in this repository, at most once a
  session, and only when it has to go online. If that fails, it uses the last ones it knows. The user's
  own choice always comes first.
- **Bhoopatam does not use overpass-api.de**, the best-known server for this data, and does not
  suggest it. Volunteers run it for people who edit OpenStreetMap. The [OpenStreetMap
  wiki](https://wiki.openstreetmap.org/wiki/Overpass_API) strongly discourages apps that only use
  the data, and [its terms](https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/)
  allow about 10 requests a minute for all users of an app together.
- **Another map server can be used**, with `options(bhoopatam.tiles_url = )` or `BHOOPATAM_TILES_URL`,
  which can include a key. It must serve the OpenMapTiles layout. No key is ever needed for the
  default. Messages show only the server's name, never the key.
- **A busy server is asked again**, up to three times with longer and longer waits, and one that is
  silent or refuses only once more. Neither is blamed on the user's connection. The servers are free
  and shared, so patience is polite.
- **A server that refuses is left alone for 15 minutes**, even if the user runs the command again. It
  may have blocked them for downloading a lot, and asking more could make that last longer. This is
  forgotten when R is closed, and maps already in the cache still work.
- **`cache_clear()` says that maps must be downloaded again**, but does not ask for confirmation, so
  scripts keep working.
- **The map is kept in tiles**, about 2.4 km wide at the equator, which overlapping maps share. Moving
  a map only fetches the tiles that are missing, and zooming in fetches nothing.
- **Only finished shapes are kept**, not the raw tiles, so opening a map again is quick.
- **The cache is limited to 200 MB** of maps. The tiles unused for longest are removed first.

## The map

- **The sea and inland water are told apart by the map itself**, which marks the ocean separately.
- **Parks include nature reserves**, but not wider protected areas, which can cover whole towns.
- **Inland water is never treated as sea.** Where the two meet, one colour fades into the other,
  over three times the width of the opening and at most 1.5 km.
- **Sea without inland water:** a note, once per place, says that harbours and backwaters may look
  like land. Without the inland water there is no way to tell whether the two meet.
- **Road lines get thinner as the distance grows**, by its square root, and thicker close up,
  up to double. `width` adjusts them further.
- **The fade is a soft vignette.** It comes in by the same distance from every edge, a quarter of
  the page's shorter side, so it looks alike on every page shape. It is 70% strong at the edges, and a
  little more in the corners.

## The page

- **30 × 30 cm by default.** `paper = "A3"` and `orientation = "landscape"` also work. Units are
  SI by default.
- **The preview fills its window**, as ggplot2's plots do, and shows more or less of the map to fit.
  If a page size was chosen, the preview keeps that shape instead.
- **Lines and text scale with the page's shorter side**, so a small and a large print look alike.
- **Text is drawn as shapes in every format**, so SVG and PDF files look right without the fonts.

## Text

- **Title:** the English name, `"local"` with a language code such as `"ml"`, or any text.
  The code is needed because OpenStreetMap's main name in India is often the English one.
- **A language on its own is enough.** `language = "ml"` gives the local name without `"local"`, and in
  `make_poster()` it covers the title and the subtitle.
- **If a place has no separate name in a language, its main name is used if it is in that language.** That
  is only taken for certain in countries with one national language, such as Málaga in Spain. Elsewhere
  the call stops and lists the languages there are.
- **Subtitle:** the English name of the country or the place, `"local"` with a language code for the
  country, or any text. The countries' names come with the package, from Unicode's CLDR, so nothing
  has to be looked up.
- **Coordinates are shown by default** and can be turned off.
- **Only Latin text is capitalised and letter-spaced.** It would break other scripts.
- **Fonts are named, not supplied as files.** The computer is searched first, then Google Fonts.
  The default is Noto Sans, which has matching fonts for many scripts. If a font cannot
  be found, the call stops. If it lacks the letters needed, the matching Noto Sans is used, and the
  user is told if they had chosen the font. A chosen font is never swapped silently.
- **Lines of text are placed by the real height and depth of their letters**, so hanging and tall
  letters never touch, whatever the script.
- **Text has a faint glow** in the colour of the paper, so the map does not run into it. Its width
  is 8% of the letters' height, so small text does not get too much. The credit always gets a
  readable colour, even if the theme's is not.

## Look

- **Themes are JSON files**, one each. Twelve are included, five light and seven dark.
- **`panchavarna` uses the five colours of Kerala's temple murals**: red land, green water and
  parks, ochre roads, lime white text, and a lamp black fade.
- **The default is `bhoopatam_dark`**, with `bhoopatam_light` as its light partner. Light and dark
  are tuned separately, but share one green for parks.
- **Colours come only from the theme**, so there is one place to change them. `theme_poster()` can
  also change single colours.
- **A theme file can be short.** Colours that are left out are worked out from the others, and
  misspelt names stop with a message. Themes made for maptoposter also work.
- **The credit and the logo stamp are always there.** The credit is required by the licences of the
  data and its layout. For print, the [OpenStreetMap
  Foundation](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) asks for the address
  openstreetmap.org/copyright in full. It is on two lines, beside the stamp. Neither can be turned
  off.

## Saving

- **`save_poster()` writes PNG, SVG, or PDF**, chosen by the file name. It replaces an existing
  file, as `ggsave()` does.
- **The page size can be given when saving**, and that one wins. Otherwise it is the one given to
  `poster()`, or 30 × 30 cm.
- **A file is only replaced once the new one is finished**, so a failure never spoils an earlier
  poster.

## Licence

- **GPL-2.0-only WITH Universal-FOSS-exception-1.0.** Never GPLv3, never "or later". The exception
  allows use with free software under other licences, such as `s2`, which is under Apache-2.0.
- `DESCRIPTION` says `GPL-2 | file LICENSE`, because R does not recognise the full name.
