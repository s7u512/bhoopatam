# names that are not known are explained

    Code
      poster_title("local")
    Condition
      Error:
      ! `"local"` needs a `language`, such as "ml" for Malayalam.
      i OpenStreetMap's main name for a place is often the English one.
    Code
      poster(place) + poster_title("local", language = "ta")
    Condition
      Error:
      ! OpenStreetMap has no name for Tiny in the language "ta".
      i It has names in: ml and hi.
      i You can also type the name yourself: `poster_title("...")`.
    Code
      poster(nowhere) + poster_subtitle()
    Condition
      Error:
      ! The country of Tiny is not known.
      i Type it yourself: `poster_subtitle("...")`, or use `NULL` for none.
    Code
      poster_title(size = "big")
    Condition
      Error:
      ! `size` must be a number of points above 0, such as 40.

# the subtitle can be the country's name in another language

    Code
      poster_subtitle("local")
    Condition
      Error:
      ! `"local"` needs a `language`, such as "ml" for Malayalam.
      i OpenStreetMap's main name for a place is often the English one.
    Code
      poster(tiny_place()) + poster_subtitle("local", language = "xx")
    Condition
      Error:
      ! There is no name for India in the language "xx".
      i Use `"country"` for the English name, or type it yourself.

