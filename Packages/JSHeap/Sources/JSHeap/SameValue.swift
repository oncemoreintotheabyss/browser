extension JSHeap {
  /// SameValue ( x, y ): Object.is. Distinguishes +0 from -0, and treats
  /// NaN as the same as itself.
  ///
  /// ECMA-262 section 7.2.9: <https://tc39.es/ecma262/#sec-samevalue>
  public func sameValue(_ left: JSValue, _ right: JSValue) -> Bool {
    if let leftNumber = left.number {
      guard let rightNumber = right.number else { return false }
      // Number::sameValue (6.1.6.1.14). NaNs are canonical, so comparing
      // bits is NaN equal to NaN and +0 different from -0.
      return leftNumber.bitPattern == rightNumber.bitPattern
    }
    return sameValueNonNumber(left, right)
  }

  /// SameValueNonNumber ( x, y ), also answering false when SameType is
  /// false. BigInts are interned, so BigInt::equal is comparing cells.
  ///
  /// ECMA-262 section 7.2.11: <https://tc39.es/ecma262/#sec-samevaluenonnumber>
  func sameValueNonNumber(_ left: JSValue, _ right: JSValue) -> Bool {
    if left == right { return true }
    if let leftString = left.string, let rightString = right.string {
      return stringsEqual(leftString, rightString)
    }
    // Undefined, null, and booleans have one encoding per value, BigInts one
    // cell per value, and symbols and objects compare by identity, so
    // different bits are different values.
    return false
  }
}
