# The page asks the view to scroll with a numbered `ScrollRequest`, which the view applies to a `ScrollPosition`; the view reports its offset (content offset plus the top inset) back with `onScrollGeometryChange`

Rejected: binding a `ScrollPosition` held by the page, which the scroll view writes on every user scroll and which then invalidates every observer of the page.
The offset is not observed, so scrolling does not redraw anything.
