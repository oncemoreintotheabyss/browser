# Quantifier bounds saturate at `Int.max`

DecimalDigits has no limit, but no input is longer than `Int.max`, so a saturated bound matches the same strings.
The `{n,m}` order check compares the digits exactly, so it is not fooled by saturation.
