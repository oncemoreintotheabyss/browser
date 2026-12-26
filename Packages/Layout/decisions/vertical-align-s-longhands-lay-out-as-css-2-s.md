# vertical-align's longhands lay out as CSS 2's values

Layout reads `alignment-baseline` and `baseline-shift`, the longhands of `vertical-align`, and lays each box out as the CSS 2 value nearest it.
`baseline-shift` moves the box from where `alignment-baseline` puts it, except `top` and `bottom`, which align to the line box, and `center`, which is taken as CSS 2's `middle`, as browsers lay it out.
The baselines Layout has no font metrics for take the nearest CSS 2 value: `alphabetic`, `hanging`, and `mathematical` are `baseline`, `central` is `middle`, and `ideographic` is `text-bottom`.
A percentage of `baseline-shift` is resolved here against the box's own `line-height`, since the contract keeps it a percentage.
A table cell is aligned to the middle of its row for `alignment-baseline: middle` or `central` or `baseline-shift: center`, and to the bottom for `baseline-shift: bottom`.
`baseline-source` picks an inline-block's first or last line's baseline (`AtomicBaseline`); with `first` or `last` the box sits by that line even when its `overflow` is not `visible`, as css/css-inline's baseline-source tests expect, and only `auto` keeps CSS 2's bottom margin edge.
`dominant-baseline` is not read: every box is aligned by the alphabetic baseline.
Rejected: a CSS 2 `vertical-align` value worked out in Style, which would hide the longhands' parts from Layout and lose `vertical-align: middle 10px`.
