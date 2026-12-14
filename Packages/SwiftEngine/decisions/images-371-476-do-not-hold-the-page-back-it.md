# Images (#371, #476) do not hold the page back: it is shown once its stylesheets are in, with the images decoded by then, and rendered again as more land (`PageArrivals`), as browsers do

An image not yet loaded is an empty box sized by its attributes, so a page whose images have no `width` and `height` moves when they arrive.
Renders are coalesced: `PageArrivals.updates` keeps only the newest document while one renders.
Each band keeps the last rendering's picture until its new one is drawn, when the sizes match, so a redraw does not blank the page.
The view stays on the element under the middle of its top edge as content above grows (`RenderedPage.scrollAnchor`, a simplified CSS Scroll Anchoring); its two walks of the fragment tree run on the main actor, about 17 ms on `long.html` in a debug build.
When rendering takes longer than the images (a Wikipedia article: about 4 s to render in a debug build, under 1 s for everything to arrive), the first rendering already has them all.
Rejected: waiting for images with the stylesheets (#371's first version), which made a page wait for its slowest image.
The decoded images are kept whole for the document's life in `PageImages` (not `Images`' byte-budgeted `ImageCache`), since every rendering of the page draws from them; a cache that can drop images needs drawing that can fetch them again.
