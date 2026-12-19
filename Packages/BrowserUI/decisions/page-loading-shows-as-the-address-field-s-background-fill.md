# Page loading shows as the address field's background fill (issue 1517), not a bar over the page, with the clear held back 0.6 seconds after a load ends

`AddressLoadingFill` is a rectangle drawn behind the address field, as wide as the load has reached, clipped to the field's shape; on macOS the focus ring is drawn over it in the same capsule.
A page's progress drops from the last load's 1.0 to 0.1 as a load starts and jumps to 1.0 as it ends, so the fill jumps back without animating (`LoadingFill.animates(to:)`) and clears only after it has filled.
The 0.6 seconds was tuned by eye in the app with the owner for the old bar (0.3 cleared at about two thirds full).
On iOS the rounded-border field paints an opaque background, so the fill is a tint over the field instead of under it.
With Reduce Motion on, the fill does not slide; it only fades in and out.
Rejected: the linear `ProgressView` at the top of the page (issue 720, #1373 judgment call 8), the system's look but a second place to watch; and a `ProgressView` in the field, whose system animation slid backwards at the start of each load and cannot be told apart from SwiftUI's.
