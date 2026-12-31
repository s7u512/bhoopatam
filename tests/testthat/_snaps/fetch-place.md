# if one layer fails, the others are kept and only it is fetched again

    Code
      fetch_kochi(sea = TRUE, water = TRUE, parks = TRUE)
    Condition
      Error:
      ! The map is not complete. Still missing: inland water and parks.
      i Kept for next time: roads and coastline.
      i Run the same command again to fetch only what is missing.
      Caused by error:
      ! The map server did not return the inland water.
      x It answered with error 504.
      i It is a free, shared service. Please try again in a few minutes.

# a server that goes silent is asked once more, and is not blamed on the connection

    Code
      suppressMessages(fetch_kochi(sea = TRUE))
    Condition
      Error:
      ! The map is not complete. Still missing: coastline.
      i Kept for next time: roads.
      i Run the same command again to fetch only what is missing.
      Caused by error:
      ! The map server did not return the coastline.
      x It did not answer in time.
      i It is a free, shared service. Please try again in a few minutes.

# a server that refuses the connection is asked once more, and then left alone

    Code
      suppressMessages(fetch_kochi(sea = TRUE))
    Condition
      Error:
      ! The map is not complete. Still missing: coastline.
      i Kept for next time: roads.
      i When the server lets you in again, the same command fetches only what is missing.
      Caused by error:
      ! The map server did not return the coastline.
      x "maps.example" refused the connection.
      i It may be overloaded, or it may have blocked you for a while after many downloads.
      i Please wait a few hours before you try again. Maps you already have still work.

---

    Code
      suppressMessages(fetch_kochi(sea = TRUE))
    Condition
      Error:
      ! The map is not complete. Still missing: coastline.
      i Kept for next time: roads.
      i When the server lets you in again, the same command fetches only what is missing.
      Caused by error:
      ! The map server did not return the coastline.
      x "maps.example" refused the connection a short while ago, so it was not asked again.
      i It may be overloaded, or it may have blocked you for a while after many downloads.
      i Please wait a few hours before you try again. Maps you already have still work.

# without a map server, nothing is downloaded, but kept maps still work

    Code
      fetch_kochi(sea = TRUE)
    Condition
      Error:
      ! No map server is chosen, so the map cannot be downloaded.
      i Set the address of an Overpass server with `options(bhoopatam.overpass_url = )`.
      i To keep your choice, set `BHOOPATAM_OVERPASS_URL` in your '.Renviron' file.
      i Maps you already have work without one.

# a map server's address that is not one is explained, without showing a key

    Code
      overpass_url()
    Condition
      Error:
      ! The map server's address is not a full web address.
      i It should look like "https://example.org/api/interpreter".
      i It is set in `options(bhoopatam.overpass_url = )` or `BHOOPATAM_OVERPASS_URL`.

# a downloaded place works offline, and a new one says why it cannot

    Code
      fetch_place("Chennai", "India")
    Condition
      Error:
      ! Could not reach "nominatim.openstreetmap.org".
      x Could not resolve host
      i Check your internet connection, then run the same command again.

# coordinates where there is no place need a name

    Code
      fetch_place(15, 65)
    Condition
      Error:
      ! OpenStreetMap knows no town or city at these coordinates.
      i Add a name for the title: `fetch_place(lat, lon, "Name")`.
      i Or check that the numbers are not swapped. Latitude comes first.

# a place that makes no sense is explained

    Code
      fetch_place("Kochi", "India", 5000)
    Condition
      Error:
      ! Could not make out which place you want.
      i Give a name: `fetch_place("Mumbai", "India")`
      i or coordinates: `fetch_place(18.9277, 72.8342, "Mumbai", "India")`
      i Everything after the place needs its name, such as `distance = 5000`.
    Code
      fetch_place(9.95)
    Condition
      Error:
      ! Could not make out which place you want.
      i Give a name: `fetch_place("Mumbai", "India")`
      i or coordinates: `fetch_place(18.9277, 72.8342, "Mumbai", "India")`
      i Everything after the place needs its name, such as `distance = 5000`.
    Code
      fetch_place()
    Condition
      Error:
      ! Could not make out which place you want.
      i Give a name: `fetch_place("Mumbai", "India")`
      i or coordinates: `fetch_place(18.9277, 72.8342, "Mumbai", "India")`
      i Everything after the place needs its name, such as `distance = 5000`.
    Code
      fetch_place("Kochi", dist = 5000)
    Condition
      Error:
      ! `fetch_place()` has no argument called `dist`.

# mistakes in the arguments are explained

    Code
      fetch_place("Kochi", distance = 25000)
    Condition
      Error:
      ! `distance` must be between 500 and 20,000 metres.
      i It is measured from the centre to the farther edges of the page.
    Code
      fetch_place("Kochi", lat = 9.95)
    Condition
      Error:
      ! Give both `lat` and `lon`, or neither.
    Code
      fetch_place("Kochi", sea = "yes")
    Condition
      Error:
      ! `sea` must be `TRUE` or `FALSE`.
    Code
      fetch_place("Kochi", roads = "walking")
    Condition
      Error in `fetch_place()`:
      ! `roads` must be one of "driving" or "all", not "walking".

# printing a place shows which layers it has

    Code
      print(fetch_kochi(water = TRUE))
    Output
      Kochi, India (9.9679° N, 76.2444° E), 2.5 km
      ✔ roads (driving)   ✖ sea   ✔ water   ✖ parks

