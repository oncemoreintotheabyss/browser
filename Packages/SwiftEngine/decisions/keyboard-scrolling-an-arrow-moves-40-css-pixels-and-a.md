# Keyboard scrolling: an arrow moves 40 CSS pixels and a page seven eighths of the viewport, as in Chromium; space and shift-space page, home and end and command-up and command-down go to the ends, as on macOS

Option-arrows are left alone.
The scroll is immediate, not animated.
The keys work only while the page has the focus, which a click on it gives (`focusable()` with the focus ring hidden), so typing in the address bar is never taken.
The keys are handled by the page rather than left to the scroll view so that they share the page's scroll position, its limits, and its tests.
