/// An ECMAScript language value, NaN-boxed in 64 bits.
///
/// A Number is stored as its own IEEE 754 bits, with every NaN canonicalized
/// to the positive quiet NaN `0x7FF8_0000_0000_0000`. Every other value lives
/// in the negative quiet NaN space, which no canonical Number occupies: the
/// top 13 bits are set, the next 3 are a tag, and the low 48 are a payload.
/// For a string, symbol, BigInt, or object the payload is the cell's row index in the
/// heap that made it, so a `JSValue` is meaningful only with that heap, as a
/// `NodeID` is with its `DOMTree`.
///
/// `==` compares bits: it is identity, not any of the language's equalities.
/// Two different string cells with the same contents are `!=` here; ask the
/// heap for `sameValue`, `sameValueZero`, or `isStrictlyEqual`.
///
/// ECMA-262 section 6.1: <https://tc39.es/ecma262/#sec-ecmascript-language-types>
public struct JSValue: Hashable, Sendable, BitwiseCopyable {
  @usableFromInline let bits: UInt64

  @usableFromInline init(bits: UInt64) {
    self.bits = bits
  }

  @usableFromInline static let boxedPrefix: UInt64 = 0xFFF8_0000_0000_0000
  @usableFromInline static let canonicalNaN: UInt64 = 0x7FF8_0000_0000_0000
  @usableFromInline static let payloadMask: UInt64 = 0x0000_FFFF_FFFF_FFFF

  @usableFromInline init(_ tag: Tag, payload: UInt64) {
    bits = Self.boxedPrefix | (tag.rawValue << 48) | payload
  }

  /// The tag of a boxed value. Never read for a Number.
  @usableFromInline enum Tag: UInt64 {
    /// Not a language value: a hole in an array's elements, or a slot not yet
    /// written. Never visible to scripts.
    case empty = 0
    case undefined = 1
    case null = 2
    case boolean = 3
    case string = 4
    case symbol = 5
    case object = 6
    case bigInt = 7
  }

  @inlinable var isBoxed: Bool { bits & Self.boxedPrefix == Self.boxedPrefix }

  @inlinable func has(_ tag: Tag) -> Bool {
    bits & ~Self.payloadMask == Self.boxedPrefix | (tag.rawValue << 48)
  }

  @inlinable var payload: UInt32 { UInt32(truncatingIfNeeded: bits) }
}

extension JSValue {
  public static let undefined = Self(.undefined, payload: 0)
  public static let null = Self(.null, payload: 0)
  public static let `true` = Self(.boolean, payload: 1)
  public static let `false` = Self(.boolean, payload: 0)

  /// A hole or an unwritten slot. Not a language value: scripts never see
  /// it. The interpreter uses it for a binding in its temporal dead zone,
  /// and must never store it in a property.
  public static let empty = Self(.empty, payload: 0)

  @inlinable public static func number(_ number: Double) -> Self {
    Self(bits: number.isNaN ? canonicalNaN : number.bitPattern)
  }

  @inlinable public static func boolean(_ boolean: Bool) -> Self {
    boolean ? .true : .false
  }

  @inlinable public static func string(_ string: JSString) -> Self {
    Self(.string, payload: UInt64(string.index))
  }

  @inlinable public static func symbol(_ symbol: JSSymbol) -> Self {
    Self(.symbol, payload: UInt64(symbol.index))
  }

  @inlinable public static func object(_ object: JSObject) -> Self {
    Self(.object, payload: UInt64(object.index))
  }

  @inlinable public static func bigInt(_ bigInt: JSBigInt) -> Self {
    Self(.bigInt, payload: UInt64(bigInt.index))
  }
}

extension JSValue {
  @inlinable public var isNumber: Bool { !isBoxed }
  @inlinable public var isUndefined: Bool { bits == Self.undefined.bits }
  @inlinable public var isNull: Bool { bits == Self.null.bits }
  @inlinable public var isNullish: Bool { isUndefined || isNull }
  @inlinable public var isBoolean: Bool { has(.boolean) }
  @inlinable public var isString: Bool { has(.string) }
  @inlinable public var isSymbol: Bool { has(.symbol) }
  @inlinable public var isObject: Bool { has(.object) }
  @inlinable public var isBigInt: Bool { has(.bigInt) }
  @inlinable public var isEmpty: Bool { bits == Self.empty.bits }

  @inlinable public var number: Double? {
    isNumber ? Double(bitPattern: bits) : nil
  }

  @inlinable public var boolean: Bool? {
    isBoolean ? payload != 0 : nil
  }

  @inlinable public var string: JSString? {
    isString ? JSString(index: payload) : nil
  }

  @inlinable public var symbol: JSSymbol? {
    isSymbol ? JSSymbol(index: payload) : nil
  }

  @inlinable public var object: JSObject? {
    isObject ? JSObject(index: payload) : nil
  }

  @inlinable public var bigInt: JSBigInt? {
    isBigInt ? JSBigInt(index: payload) : nil
  }
}
