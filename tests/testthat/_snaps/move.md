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
      i From here, `zoom` can be from 0.16 to 8.
    Code
      move_place(kochi, zoom = -0.5)
    Condition
      Error:
      ! `zoom` must be a number above 0.
      i Use `zoom = 2` to look closer, or `zoom = 0.5` to see more.
    Code
      move_place(move_place(kochi, distance = 500), zoom = 2)
    Condition
      Error:
      ! A `zoom` of 2 would show 0.25 km from the centre.
      i This map is already as close as it can be (0.5 km).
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

# each update of the frame goes on from the last poster shown

    Code
      update_frame(north = 500)
    Condition
      Error:
      ! No poster has been shown yet.
      i Make one with `make_poster()`, and print it first.

---

    Code
      update_frame(p, north = 500)
    Condition
      Error:
      ! `update_frame()` works on the last poster you saw, so it does not take one.
      i To move a certain poster, use `p <- update_poster(p, ...)`.

# a move can be added with +, and leaves the last poster shown alone

    Code
      p + p
    Condition
      Error:
      ! A poster cannot be added to another poster.
      i `update_frame()` and `update_poster()` return a whole poster.
      i To move or zoom the map with `+`, use `poster_frame()`.

