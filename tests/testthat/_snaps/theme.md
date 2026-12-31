# mistakes in themes are explained

    Code
      theme_poster("laterit")
    Condition
      Error:
      ! There is no theme called "laterit".
      i Did you mean "laterite"?
      i `list_themes()` shows them all. For your own, give the path of a JSON file.
    Code
      theme_poster("missing.json")
    Condition
      Error:
      ! There is no file at 'missing.json'.
    Code
      theme_poster("laterite", watr = "#0000FF")
    Condition
      Error:
      ! "watr" is not a colour of a theme.
      i The names are: "bg", "text", "fade", "sea", "water", "parks", "road_motorway", "road_primary", "road_secondary", "road_tertiary", "road_residential", and "road_path".
    Code
      theme_poster("laterite", sea = "blueish")
    Condition
      Error:
      ! The theme's sea must be a colour.
      i Write it like "#429EF5".

