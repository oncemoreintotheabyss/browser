# The loading bar (issue 720) stays a linear `ProgressView`, for the system's look, with each load given an indicator of its own (`.id`) and the fade held back 0.6 seconds after a load ends

On macOS that `ProgressView` is the system's progress indicator, which animates every change of value itself, and a page's progress drops from the last load's 1.0 to 0.1 as a load starts and jumps to 1.0 as it ends: the bar slid backwards as it appeared and faded before it filled.
Scoping SwiftUI's animation to the opacity did not help, since the animation is not SwiftUI's.
The 0.6 seconds was tuned by eye in the app with the owner (0.3 faded at about two thirds full).
Rejected: a bar drawn as a scaled rectangle, which behaved but did not look like the system's.
