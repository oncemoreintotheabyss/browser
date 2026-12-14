# Bands are drawn off the main actor into `CGImage`s and kept (`BandImageCache`), so scrolling over a drawn band only shows its picture again

A picture is keyed by rendering, band, and display scale; showing a new rendering (a new document, width, or scale) drops the others; at most 24 are kept, least recently used first (7.4 MB each at 900 by 1024 at 2x, so about 180 MB).
A band is drawn once even if asked for twice while drawing, and a picture finished for a rendering no longer shown is dropped.
Until its picture lands a band is blank at its size.
Rejected: keeping every band (a long page at 2x is gigabytes), and drawing in `DisplayListView`'s body on the main actor, which cost every newly visible band 7 to 8 ms (release) of the main actor before Raster culled, and drew again whenever the view was rebuilt.
