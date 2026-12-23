# Easing functions keep their keywords and leave out linear() with stops

`animation-timing-function` and `transition-timing-function` compute to `StyleOutput.EasingFunction`, which keeps `ease`, `ease-in`, `ease-out`, `ease-in-out`, and `linear` as keywords, since CSS Easing 2 computes them as specified and browsers serialize them so.
`step-start` and `step-end` become `steps(1, start)` and `steps(1, end)`, as section 4 says they compute.
`start` and `end` stay apart from `jump-start` and `jump-end`, which they behave as, because each serializes as written; `steps()` with `end` or `jump-end` serializes without its position.
Rejected: computing the keywords to `cubic-bezier()` values, which would serialize them wrongly.
`linear()` with stops is not parsed yet (#2454): a declaration that uses it is dropped.
