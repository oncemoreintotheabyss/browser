/// A property key: a String or a Symbol.
///
/// A String key is always held as its atom, and a String that is an array
/// index (a canonical numeric string for an integer from 0 to 2^32 − 2) is
/// held as that integer instead, so the element store can find it without
/// parsing. Make keys from strings with `JSHeap.propertyKey(_:)`, which does
/// both; that keeps one key per property, so `==` on keys is key equality.
///
/// ECMA-262 section 6.1.7: <https://tc39.es/ecma262/#sec-object-type>
public struct PropertyKey: Hashable, Sendable, BitwiseCopyable {
  enum Storage: Hashable, Sendable {
    case index(UInt32)
    case string(JSString)
    case symbol(JSSymbol)
  }

  /// The kind in the high 32 bits (0 an index, 1 a string, 2 a symbol) and
  /// the index or the cell's row in the low 32, so comparing and hashing a
  /// key is one word.
  private let bits: UInt64

  init(storage: Storage) {
    bits =
      switch storage {
      case .index(let index): UInt64(index)
      case .string(let string): 1 << 32 | UInt64(string.index)
      case .symbol(let symbol): 2 << 32 | UInt64(symbol.index)
      }
  }

  var storage: Storage {
    let payload = UInt32(truncatingIfNeeded: bits)
    switch bits >> 32 {
    case 0: return .index(payload)
    case 1: return .string(JSString(index: payload))
    default: return .symbol(JSSymbol(index: payload))
    }
  }

  /// The largest array index, 2^32 − 2.
  public static let largestArrayIndex: UInt32 = 4_294_967_294

  /// The key for an array index, which must be at most 2^32 − 2.
  public static func index(_ index: UInt32) -> Self {
    precondition(index <= largestArrayIndex, "An array index is at most 2^32 - 2")
    return Self(storage: .index(index))
  }

  public static func symbol(_ symbol: JSSymbol) -> Self {
    Self(storage: .symbol(symbol))
  }

  /// The array index this key is, if it is one.
  public var arrayIndex: UInt32? {
    bits >> 32 == 0 ? UInt32(truncatingIfNeeded: bits) : nil
  }

  public var symbol: JSSymbol? {
    if case .symbol(let symbol) = storage { return symbol }
    return nil
  }

  /// The atom of a String key that is not an array index.
  public var atom: JSString? {
    if case .string(let string) = storage { return string }
    return nil
  }
}

extension JSHeap {
  /// The property key for a String, which becomes an array index key if it
  /// is one, and otherwise the atom for its code units.
  public mutating func propertyKey(_ string: JSString) -> PropertyKey {
    if let index = arrayIndex(of: codeUnits(of: string)) { return .index(index) }
    return PropertyKey(storage: .string(atomize(string)))
  }

  /// The property key for the UTF-16 code units of `string`.
  public mutating func propertyKey(_ string: String) -> PropertyKey {
    if let index = arrayIndex(of: string.utf16) { return .index(index) }
    return PropertyKey(storage: .string(atom(string)))
  }

  /// The key as a language value: its symbol, its atom, or a new string for
  /// an array index.
  public mutating func value(of key: PropertyKey) -> JSValue {
    switch key.storage {
    case .index(let index): .string(makeString(String(index)))
    case .string(let string): .string(string)
    case .symbol(let symbol): .symbol(symbol)
    }
  }

  /// The integer a string of code units denotes if it is an array index: the
  /// decimal digits of an integer from 0 to 2^32 − 2, without leading zeros,
  /// which is exactly what Number::toString writes for such an integer.
  ///
  /// ECMA-262 section 6.1.7: <https://tc39.es/ecma262/#array-index>
  func arrayIndex(of units: some Collection<UInt16>) -> UInt32? {
    guard !units.isEmpty, units.count <= 10 else { return nil }
    if units.count > 1, units.first == 0x30 { return nil }
    var value: UInt64 = 0
    for unit in units {
      guard (0x30...0x39).contains(unit) else { return nil }
      value = value * 10 + UInt64(unit - 0x30)
    }
    return value <= UInt64(PropertyKey.largestArrayIndex) ? UInt32(value) : nil
  }
}
