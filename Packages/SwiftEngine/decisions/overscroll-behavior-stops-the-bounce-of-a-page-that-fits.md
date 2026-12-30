# overscroll-behavior stops the bounce of a page that fits, which is all SwiftUI can do

`overscroll-behavior-y: none` or `chain` on the root gives the page's scroll view `ScrollBounceBehavior.basedOnSize`, so a page that fits its view does not bounce.
A page that scrolls still bounces at its ends.

The evidence is SwiftUI's interface in the macOS 27.3 SDK: `ScrollBounceBehavior` has `automatic`, `always`, and `basedOnSize`, and nothing else in `ScrollView`'s modifiers or in `ScrollTargetBehavior` turns the bounce off.
A `ScrollTargetBehavior` moves where a scroll comes to rest, not the bounce on the way there.

Rejected:

- Setting the scroll position back while it is past an edge, which fights the scroll view's own animation.
- Offsetting the canvas by as much as the view is scrolled past an edge, so the page looks still while the scroll view bounces behind it.
  It might work, but it can only be judged by eye in the running app, and a mistake with the content insets would leave every such page out of place.
- AppKit's and UIKit's scroll views, which can turn it off: the project is SwiftUI only.

The engine's own scroll containers (#2747) will not have this limit (#3844).
