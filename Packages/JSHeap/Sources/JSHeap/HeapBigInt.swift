import JSNumerics

/// A BigInt cell: its mathematical value.
///
/// ECMA-262 section 6.1.6.2: <https://tc39.es/ecma262/#sec-ecmascript-language-types-bigint-type>
struct BigIntRow {
  var value: BigInteger

  static let dead = Self(value: .zero)
}

/// The BigInt cells and the table that interns them. A class, unlike the
/// rest of the heap, so that reading a BigInt64Array's element, which the
/// heap's non-mutating internal methods do, can make the BigInt it holds.
/// It never leaves the heap that owns it.
final class BigIntCells {
  var arena = CellArena<BigIntRow>()
  var table: [BigInteger: UInt32] = [:]
  /// Cells made since the last collection, which count toward the next.
  var allocatedSinceCollection = 0
}

/// BigInts are interned, like atoms: there is one cell per value, so two
/// BigInt values are the same value exactly when they name the same cell,
/// and every equality and `Map` key needs no special case. The table is weak:
/// a value nothing refers to is dropped from it when its cell is swept.
extension JSHeap {
  /// The BigInt with this value, made if there is none yet.
  public func makeBigInt(_ value: BigInteger) -> JSBigInt {
    if let index = bigInts.table[value] { return JSBigInt(index: index) }
    bigInts.allocatedSinceCollection += 1
    let index = bigInts.arena.allocate(BigIntRow(value: value))
    bigInts.table[value] = index
    return JSBigInt(index: index)
  }

  /// The mathematical value of a BigInt.
  public func value(of bigInt: JSBigInt) -> BigInteger {
    bigInts.arena[bigInt.index].value
  }
}
