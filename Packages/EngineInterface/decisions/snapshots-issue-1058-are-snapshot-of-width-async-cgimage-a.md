# Snapshots (issue 1058) are `snapshot(of:width:) async -> CGImage?`: a region in the page's CSS pixels, from the document's top-left as laid out now, drawn exactly `width` pixels wide in the region's proportions, whether or not the content view is on screen, so background tabs get thumbnails

A `CGImage` rather than image file bytes (as `PageIcon` has): it is drawn at once, never stored, and both engines have one in hand.
The app decides when to snapshot (after each load) and how to crop.
What lies outside the laid-out content is clear: a page laid out narrower than the region leaves a clear strip at the right.
Rejected: a snapshot as observable state on `Page` (every page would draw one on every load, wanted or not), and a scale parameter instead of a width (the caller knows the width it shows).
