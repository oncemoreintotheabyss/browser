# animation-duration takes Animations 1's grammar, without auto

`animation-duration` parses CSS Animations 1's `<time [0s,∞]>#`, and its computed value is a list of seconds in `StyleOutput`.
CSS Animations 2 adds `auto`, which means 0s for a CSS animation and the timeline's duration for a scroll-driven one; carrying it would need a keyword in the contract that nothing reads before animations run.
Rejected: accepting `auto` and computing it to 0s, which would serialize it wrongly as `0s`.
`auto` comes with animations, or with a page that tests it.
