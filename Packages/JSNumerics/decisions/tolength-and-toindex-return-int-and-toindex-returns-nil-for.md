# `toLength` and `toIndex` return `Int`, and `toIndex` returns `nil` for the RangeError case

Their results are always within 0...2^53 - 1, and callers use them as lengths and offsets.
`toIntegerOrInfinity` returns `Double` because it can return an infinity.
