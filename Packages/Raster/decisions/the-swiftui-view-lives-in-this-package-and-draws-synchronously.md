# The SwiftUI view lives in this package and draws synchronously

`DisplayListView` is one small file here, not a third package.
It needs nothing but a `Rasterizer` and SwiftUI, which is a system framework every consumer of the view already links; a package of its own would add a manifest, scripts, and a CI job for forty lines.
Move it out if it grows a scroll view, tiling, or input handling: that is Compositor territory.
It draws the whole list in `body`, on the main actor, each time its inputs or the display scale change.
Rejected for now: drawing in a task and showing the previous image meanwhile.
That is the right design for a real page, and it needs the tiling and invalidation that do not exist yet.
A list that cannot be drawn leaves the view empty at its size; it does not throw or trap.

A file that imports both SwiftUI and DisplayList sees two `Color`s, `Font`s, `Rectangle`s, and `RoundedRectangle`s, and `DisplayList.Color` does not help, because `DisplayList` there means the type, not the module.
Write the module selector: `DisplayList::Color`.
