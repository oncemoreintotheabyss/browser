# The canvas is white unless the document says otherwise

When neither the root nor the body has a background, CSS leaves the canvas to the browser; browsers paint the `Canvas` system color, white in a light color scheme.
`canvasColor` lets a caller choose another (transparent, for a test of what the document itself paints).
