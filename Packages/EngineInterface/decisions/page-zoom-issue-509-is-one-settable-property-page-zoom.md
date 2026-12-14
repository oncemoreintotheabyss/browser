# Page zoom (issue 509) is one settable property, `Page.zoom`, where 1 is the page's own size

Zooming lays the page out again at the width it then has, as CSS `zoom` on the root element does, rather than scaling a picture of it, so text rewraps.
The page keeps its zoom across navigations; the app decides per-site zoom and sets it as the site changes.
The steps (Command-plus and Command-minus) are the app's; only the range is here, so no engine draws a page at a size the others refuse.
Rejected: zoom-in and zoom-out commands on `Page` (steps are a UI choice) and an engine-side per-site memory (the app owns what is remembered).
