# A flex item's automatic minimum is zero only on an axis it scrolls in

(issue 1013), as the current Flexbox and Overflow drafts say: `clip` does not scroll, and `visible` beside a scrollable value counts as `auto`, which Style applies to the computed value (issue 1172), so `ComputedStyle.scrolls(horizontally:)` reads one axis alone.
Rejected: the older Overflow text that turns `clip` into `hidden` beside a scrollable value, which would make the item scroll on both axes and contradicts the wpt page browsers pass.
