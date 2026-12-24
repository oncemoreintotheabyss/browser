/// The limit on a string's length: ECMA-262 allows up to 2^53 - 1 code units, and every engine
/// stops far below that, with a RangeError.
extension JSRuntime {
  /// Throws a RangeError when a string of `length` code units would be longer than
  /// `maximumStringLength`.
  mutating func checkStringLength(_ length: Int) throws(JSThrow) {
    guard length <= maximumStringLength else {
      throw makeError(.rangeError, "Invalid string length")
    }
  }
}
