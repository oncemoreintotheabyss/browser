# vertical-align is a shorthand of baseline-source, alignment-baseline, and baseline-shift

`vertical-align` parses as the CSS Inline 3 shorthand, `[ first | last ] || <'alignment-baseline'> || <'baseline-shift'>`, and sets its three longhands, each part left out at its initial value.
`element.style` and `getComputedStyle()` write it from the longhands in that order, leaving out the ones at their initial values, and `baseline` when all are.
A percentage of `baseline-shift` stays a percentage when computed, as CSS Inline 3 says and the parsing tests expect; Layout resolves it against the box's own `line-height`.
Rejected: keeping `vertical-align` a longhand with CSS 2's values, which drops `first`, `last`, `central`, and the other CSS Inline 3 parts, and computes `20%` to a length.
