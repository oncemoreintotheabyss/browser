# Text selection is painted into the page's display list, not over it: Paint draws the highlight behind each selected text fragment, so a selection change paints the whole page again (off the main actor) and redraws the visible bands

Measured costs are not in yet; on a long page in a debug build a drag may lag.
Rejected: an overlay above the bands (it would cover the text, or need blending Raster lacks) and a layer under them (backgrounds would hide it).
Copy is built from the laid-out lines, not from the DOM's `Range` stringifier, so its white space is what the page shows: a line break between block containers and at preserved line breaks, a space where a line wrapped at white space; `<br>` adds nothing yet because Style gives it no line break.
A double-click is a press within half a second and 4 points of the last (SwiftUI's drag gesture has no click count; the system's interval is AppKit's).
Select All reaches the page through `onCommand` with the `selectAll:` action's name made by `NSSelectorFromString`, since `#selector` would need AppKit's `NSResponder`.
The highlight is the accent color at 30% opacity, about macOS's own selected text background, since the system's selected-text color is AppKit's `NSColor`.
A single click that did not drag follows a link on release, as in browsers; a drag that starts on a link selects.
