# A tab is an item of its own, measured where it lands

`TextSpan.tabSize` (`TabSize.spaces` or `.length`, default eight spaces) sets the stops of the span's tabs, by CSS Text 3 §4.2 (`TabStops`): the next multiple of the size, or the one after when the next is nearer than half the advance of "0"; zero draws nothing.
A tab is its own item, so that its shaped advance (CoreText's default stops) is never used: placing a line sets the position after a tab to its stop, and draws no glyph for it.
Fitting measures a line with tabs piece by piece between them (`LineFitter.width(of:)`).
Letter spacing restarts after a tab, so text after a tab starts on the stop.
Known limits: stops are measured from the line's left edge, so `text-indent` or a float that moves the line moves the stops, and a right-to-left line measures from the left; the space advance is the tab's own font's, not the block container's, as the spec asks.
