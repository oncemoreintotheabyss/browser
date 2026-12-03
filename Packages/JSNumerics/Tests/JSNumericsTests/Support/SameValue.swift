/// SameValue for Numbers: NaN is the same as NaN, and `+0` is not the same
/// as `-0`. What test262's `assert.sameValue` checks.
func isSameValue(_ left: Double, _ right: Double) -> Bool {
  if left.isNaN || right.isNaN { return left.isNaN && right.isNaN }
  return left.bitPattern == right.bitPattern
}
