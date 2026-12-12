import JSNumerics

/// The element type of a typed array, the [[TypedArrayName]] without
/// `Array`: how many bytes an element takes and how a Number becomes those
/// bytes and back. DataView reads and writes the same types in either byte
/// order. BigInt64 and BigUint64 hold BigInts, not Numbers: their
/// [[ContentType]] is BigInt, and their elements go through
/// `loadBits` and `storeBits` and the heap's value conversions.
///
/// ECMA-262 section 23.2, table 71: <https://tc39.es/ecma262/#table-the-typedarray-constructors>
public enum TypedArrayElementType: UInt8, CaseIterable, Sendable {
  case bigInt64
  case bigUint64
  case float16
  case float32
  case float64
  case int16
  case int32
  case int8
  case uint16
  case uint32
  case uint8
  case uint8Clamped

  /// The Element Size: bytes per element.
  public var size: Int {
    switch self {
    case .int8, .uint8, .uint8Clamped: 1
    case .float16, .int16, .uint16: 2
    case .float32, .int32, .uint32: 4
    case .bigInt64, .bigUint64, .float64: 8
    }
  }

  /// Whether the [[ContentType]] is BigInt: BigInt64 and BigUint64.
  public var isBigInt: Bool { self == .bigInt64 || self == .bigUint64 }

  /// RawBytesToNumeric ( type, rawBytes, isLittleEndian ): the Number the
  /// `size` bytes at `offset` hold. For a BigInt type, the Number nearest
  /// the BigInt; the heap's `typedArrayValue` gives the BigInt itself.
  ///
  /// ECMA-262 section 25.1.3.15: <https://tc39.es/ecma262/#sec-rawbytestonumeric>
  public func load(from bytes: [UInt8], at offset: Int, littleEndian: Bool = true) -> Double {
    number(fromBits: loadBits(from: bytes, at: offset, littleEndian: littleEndian))
  }

  /// The `size` bytes at `offset` as an integer, the first byte lowest when
  /// little-endian, zero-extended to 64 bits.
  public func loadBits(from bytes: [UInt8], at offset: Int, littleEndian: Bool = true) -> UInt64 {
    var bits: UInt64 = 0
    for position in 0..<size {
      let byte = bytes[littleEndian ? offset + position : offset + size - 1 - position]
      bits |= UInt64(byte) << (8 * position)
    }
    return bits
  }

  /// Writes the low `size` bytes of `bits` at `offset`.
  public func storeBits(
    _ bits: UInt64,
    into bytes: inout [UInt8],
    at offset: Int,
    littleEndian: Bool = true
  ) {
    for position in 0..<size {
      let byte = UInt8(truncatingIfNeeded: bits >> (8 * position))
      bytes[littleEndian ? offset + position : offset + size - 1 - position] = byte
    }
  }

  /// NumericToRawBytes ( type, value, isLittleEndian ): writes the Number
  /// as `size` bytes at `offset`, after the type's conversion (ToInt8,
  /// ToUint8Clamp, rounding to binary32, and the rest).
  ///
  /// ECMA-262 section 25.1.3.17: <https://tc39.es/ecma262/#sec-numerictorawbytes>
  public func store(
    _ number: Double,
    into bytes: inout [UInt8],
    at offset: Int,
    littleEndian: Bool = true
  ) {
    storeBits(bits(of: number), into: &bytes, at: offset, littleEndian: littleEndian)
  }

  /// The Number an element's bits stand for.
  func number(fromBits bits: UInt64) -> Double {
    switch self {
    case .bigInt64: Double(Int64(bitPattern: bits))
    case .bigUint64: Double(bits)
    case .float16: Double(Float16(bitPattern: UInt16(truncatingIfNeeded: bits)))
    case .float32: Double(Float(bitPattern: UInt32(truncatingIfNeeded: bits)))
    case .float64: Double(bitPattern: bits)
    case .int16: Double(Int16(truncatingIfNeeded: bits))
    case .int32: Double(Int32(truncatingIfNeeded: bits))
    case .int8: Double(Int8(truncatingIfNeeded: bits))
    case .uint16: Double(UInt16(truncatingIfNeeded: bits))
    case .uint32: Double(UInt32(truncatingIfNeeded: bits))
    case .uint8, .uint8Clamped: Double(UInt8(truncatingIfNeeded: bits))
    }
  }

  /// A Number converted to the type, as the element's bits. A BigInt type
  /// never holds a Number; it gets the Number's integer part modulo 2^64.
  func bits(of number: Double) -> UInt64 {
    switch self {
    case .bigInt64, .bigUint64:
      numberToBigInt(number.isFinite ? number.rounded(.towardZero) : 0).map(Self.bits) ?? 0
    case .float16: UInt64(Float16(number).bitPattern)
    case .float32: UInt64(Float(number).bitPattern)
    case .float64: number.bitPattern
    case .int16: UInt64(UInt16(bitPattern: toInt16(number)))
    case .int32: UInt64(UInt32(bitPattern: toInt32(number)))
    case .int8: UInt64(UInt8(bitPattern: toInt8(number)))
    case .uint16: UInt64(toUInt16(number))
    case .uint32: UInt64(toUInt32(number))
    case .uint8: UInt64(toUInt8(number))
    case .uint8Clamped: UInt64(toUInt8Clamp(number))
    }
  }

  /// A BigInt modulo 2^64, as an element's bits: ToBigInt64 and
  /// ToBigUint64 have the same bits.
  ///
  /// ECMA-262 section 7.1.15: <https://tc39.es/ecma262/#sec-tobigint64>
  public static func bits(of bigInt: BigInteger) -> UInt64 {
    let low = bigIntAsUIntN(bits: 64, bigInt) ?? .zero
    let high = low.shiftedRight(by: BigInteger(32)) ?? .zero
    let lowHalf = low - (high.shiftedLeft(by: BigInteger(32)) ?? .zero)
    return UInt64(high.intValue ?? 0) << 32 | UInt64(lowHalf.intValue ?? 0)
  }

  /// The BigInt an element's bits stand for in a BigInt type.
  public func bigInt(fromBits bits: UInt64) -> BigInteger {
    let high = BigInteger(Int(bits >> 32)).shiftedLeft(by: BigInteger(32)) ?? .zero
    let unsigned = high + BigInteger(Int(bits & 0xFFFF_FFFF))
    return self == .bigInt64 ? bigIntAsIntN(bits: 64, unsigned) : unsigned
  }
}
