extension JSHeap {
  /// SameValueZero ( x, y ): what `includes`, `Map`, and `Set` use. Like
  /// SameValue, but +0 and -0 are the same.
  ///
  /// ECMA-262 section 7.2.10: <https://tc39.es/ecma262/#sec-samevaluezero>
  public func sameValueZero(_ left: JSValue, _ right: JSValue) -> Bool {
    if let leftNumber = left.number {
      guard let rightNumber = right.number else { return false }
      // Number::sameValueZero (6.1.6.1.15).
      return leftNumber == rightNumber || (leftNumber.isNaN && rightNumber.isNaN)
    }
    return sameValueNonNumber(left, right)
  }
}
