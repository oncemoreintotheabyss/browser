# Window geometry crosses the seam as one snapshot the engine asks for on each read

`WindowGeometryReading.geometry(of:)` answers the whole `WindowGeometry` of a document's window, in CSS pixels, and the engine asks each time a script reads `innerWidth`, `scrollY`, `screen.width`, or any of their kin.
The page owns the viewport, scrolling, the window, and the screen, so it answers from its own state, and nothing the engine keeps can go stale.
Rejected: a method per attribute, which spreads one concept over a dozen requirements; and the page pushing changes into the engine, which needs the engine to keep a copy and a resize or scroll path to update it, before anything fires `resize` or `scroll` events.
The document names the window, so an iframe's window can answer its own viewport, the iframe's content box, from the same conformer.
Scrolling from scripts (`scrollTo()` and its kin) is not part of it; it would be a request in the other direction.
