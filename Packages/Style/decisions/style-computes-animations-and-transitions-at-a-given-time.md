# Style computes animations and transitions at a given time

Style computes CSS animations and transitions: given a time on the document timeline, it answers each element's animated values, which is what `getComputedStyle()` returns and what every animated property goes through.
The owner decided this on #2806, where PLAN.md had put animations in the Compositor (E-14).
The Compositor later supplies the clock, and runs the animations it can run alone (`transform`, `opacity`) off the main thread, kept in sync with Style's timeline.
Rejected: animations wholly in the Compositor, which would leave `getComputedStyle()` unable to answer an animated value.
Rejected: listing the interpolation web-platform-tests before animations run, since an animation that never starts passes their endpoint checks for the wrong reason.
