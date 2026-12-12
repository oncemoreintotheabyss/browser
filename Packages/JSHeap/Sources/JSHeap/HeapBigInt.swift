import JSNumerics

/// A BigInt cell: its mathematical value.
///
/// ECMA-262 section 6.1.6.2: <https://tc39.es/ecma262/#sec-ecmascript-language-types-bigint-type>
struct BigIntRow {
  var value: BigInteger

  static let dead = Self(value: .zero)
}

/// BigInts are interned, like atoms: there is one cell per value, so two
/// BigInt values are the same value exactly when they name the same cell,
/// and every equality and `Map` key needs no special case. The table is weak:
/// a value nothing refers to is dropped from it when its cell is swept.
extension JSHeap {
  /// The BigInt with this value, made if there is none yet.
  public mutating func makeBigInt(_ value: BigInteger) -> JSBigInt {
    if let index = bigIntTable[value] { return JSBigInt(index: index) }
    noteAllocation()
    let index = bigInts.allocate(BigIntRow(value: value))
    bigIntTable[value] = index
    return JSBigInt(index: index)
  }

  /// The mathematical value of a BigInt.
  public func value(of bigInt: JSBigInt) -> BigInteger {
    bigInts[bigInt.index].value
  }
}
