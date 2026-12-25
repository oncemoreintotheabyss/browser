# vertical-align's CSS Inline 3 parts map onto CSS 2's values

`vertical-align` parses as the CSS Inline 3 shorthand, `[ first | last ] || <'alignment-baseline'> || <'baseline-shift'>`, and `element.style` writes it in that order with the initial parts left out.
Its longhands are not in `StyleOutput` yet (#3186), so the specified value is one of CSS 2's: a shift other than a literal zero wins, else the alignment.
`alphabetic` and `mathematical` are `baseline`, `central` and `center` are `middle`, `ideographic` is `text-bottom`, and the baseline source is dropped.
Rejected: keeping the CSS 2 grammar until the contract changes, which leaves valid values on real sites (`vertical-align: center`) dropped from the cascade.
Rejected: adding the longhands to Style alone, which would be a second representation beside the contract's `VerticalAlign`.
