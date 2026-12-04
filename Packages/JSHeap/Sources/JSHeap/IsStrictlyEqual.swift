extension JSHeap {
  /// IsStrictlyEqual ( x, y ): the `===` operator. NaN is not equal to
  /// itself, and +0 equals -0.
  ///
  /// ECMA-262 section 7.2.14: <https://tc39.es/ecma262/#sec-isstrictlyequal>
  public func isStrictlyEqual(_ left: JSValue, _ right: JSValue) -> Bool {
    if let leftNumber = left.number {
      guard let rightNumber = right.number else { return false }
      // Number::equal (6.1.6.1.13) is IEEE 754 equality.
      return leftNumber == rightNumber
    }
    return sameValueNonNumber(left, right)
  }
}
