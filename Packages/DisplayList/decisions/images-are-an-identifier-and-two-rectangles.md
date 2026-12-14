# Images are an identifier and two rectangles

`drawImage` names its image with an opaque `ImageIdentifier`; pixels never enter the list.
`source` is in the image's own pixels so that sprites and `object-fit` need no extra command.
Not covered yet: tiling (a repeated background is many `drawImage` commands, or a future command), and the choice of scaling filter (`image-rendering`).
