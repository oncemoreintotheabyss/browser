# A flex item's synthesized baseline is its border box's bottom across a row and its left edge across a column

(issue 518), whatever `direction` and `wrap-reverse` say, measured from the line's cross start, as wpt `align-self-baseline-with-flex-wrap.html` and browsers have it; CSS Box Alignment 3 names only the line-under edge, which a horizontal item has no counterpart of across a column.
An item written vertically has no baseline across a horizontal-tb row, and only items written horizontally count toward a row's cross size by baseline (Flexbox section 9.4, step 8).
Rejected: the right edge in a right-to-left column.
A `last baseline` item's synthesized last baseline is the same edge, measured from the line's cross end; the container's own baselines are issue 1291.
