# A failed navigation replaces the engine's content view with `NavigationFailureView` (a `ContentUnavailableView` with a Try Again button) rather than overlaying it or presenting an alert

Rejected: an alert (blocks the window and loses the address), and an overlay on top of the still-live previous page.
The engine's view comes back when the next navigation starts.
