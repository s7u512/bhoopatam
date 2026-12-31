# Roadmap

**Status:** in development. The features planned for 0.1.0 are built. Where the data comes from,
the README, help pages, and a final check are left.

## 0.1.0

- [ ] **Top priority:** follow [Nominatim's usage policy](https://operations.osmfoundation.org/policies/nominatim/)
  in full. It finds places by name, on donated servers.
  - Let the service be switched without updating the package
  - Never send more than one request a second, even from a loop
  - Link to the policy in the help pages and the README
- [ ] Choose where the map data comes from, now that overpass-api.de is not used
- [x] Package skeleton and project files
- [x] `fetch_place()` and the cache
- [x] `poster()` and the map layers
- [x] Text and fonts
- [x] Themes, `make_poster()`, and `save_poster()`
- [ ] README with posters, help pages, and a final check

What 0.1.0 does and does not do is in [`docs/decisions.md`](docs/decisions.md).

## Ideas for later

In no particular order, and none promised:

- Make a theme with a function in R
- Apply a colour look to a theme, including standard `.cube` files
- Add your own ggplot2 layers, such as a dot marking your home
- Railways and buildings
- Several places at once
- A terminal command
