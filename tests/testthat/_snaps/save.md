# mistakes in saving are explained, before anything is written

    Code
      save_poster(p, "tiny.jpg")
    Condition
      Error:
      ! 'tiny.jpg' must end in ".png", ".svg", or ".pdf".
    Code
      save_poster(p, c("tiny.png", "no/such/folder/tiny.png"))
    Condition
      Error:
      ! The folder 'no/such/folder' does not exist.
    Code
      save_poster(p, "tiny.png", paper = "A0", dpi = 1200)
    Condition
      Error:
      ! A PNG file of this size and `dpi` would be too large.
      i Use a lower `dpi`, or save it as a PDF, which is sharp at any size.
    Code
      save_poster("Kochi", "tiny.png")
    Condition
      Error:
      ! `poster` must be a poster.
      i Make one with `poster()`.

