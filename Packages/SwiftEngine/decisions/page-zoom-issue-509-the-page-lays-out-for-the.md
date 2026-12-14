# Page zoom (issue 509): the page lays out for the content view's size divided by the zoom and draws its bands at the display scale times the zoom, so zoomed text is sharp, not a stretched picture; the content view shows the canvas larger with `scaleEffect` and gives it the zoomed height

Pointer handling sits inside the scale, so hit testing and selection stay in page units.
Scroll positions are kept in page units and converted where the view reports or is asked for them (`scrollPositionDidChange`, `scroll(to:)`).
Not checked in the running app yet: whether the lazy band stack loads the right bands under `scaleEffect`.
