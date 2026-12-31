# mistakes in moving are explained

    Code
      move_place(kochi, 9.96)
    Condition
      Error:
      ! Could not make out the new centre.
      i Give a latitude and a longitude, such as `18.9277, 72.8342`.
      i Or move the map with `north` and `east`, in metres.
    Code
      move_place(kochi, "near the port")
    Condition
      Error:
      ! Could not make out the new centre.
      i Give a latitude and a longitude, such as `18.9277, 72.8342`.
      i Or move the map with `north` and `east`, in metres.
    Code
      move_place(kochi, zoom = 100)
    Condition
      Error:
      ! A `zoom` of 100 would show 0.04 km from the centre.
      x A map can show from 0.5 to 20 km.
      i This one shows 4 km now.
    Code
      move_place(kochi, zoom = 2, distance = 2000)
    Condition
      Error:
      ! Give `zoom` or `distance`, not both.
    Code
      move_place(kochi, south = 200)
    Condition
      Error:
      ! There is no argument called `south`.
    Code
      move_place("Kochi", north = 200)
    Condition
      Error:
      ! `place` must be a downloaded place, and not its name.
      i Get one with `fetch_place()`.

