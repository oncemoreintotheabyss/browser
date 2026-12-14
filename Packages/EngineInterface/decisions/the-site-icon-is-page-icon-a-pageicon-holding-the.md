# The site icon is `Page.icon`, a `PageIcon` holding the fetched image's bytes, not a URL for the app to fetch (issue 364): the icon must come through the engine's own fetching (its cookies, cache, and network rules), as the page did

The app decodes the bytes at the size and scale it shows them, so one icon serves the tab, the bookmarks, and the history.
Which icon to fetch is ranked here, `IconLink.ranked`, so both engines pick alike: sized icons at least `preferredPixelSize` (64 pixels, a 16-point icon at 3x or a 32-point one at 2x) smallest first, then smaller ones largest first, then unsized ones in document order, then `/favicon.ico`; an Apple touch icon without `sizes` counts as 180.
SVG icons are left out unless an engine can draw them (`includesVector`, below).
Rejected: a list of candidates on `Page` with a fetch command (the app would carry the engine's fetching logic), and the app passing its display scale to the engine (the bytes of an ICO or a large PNG already serve every scale).
