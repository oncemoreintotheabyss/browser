extension IDLConstantValue {
  /// The value of an `integer` token: its sign, then hexadecimal after `0x` or `0X`, octal after
  /// another leading `0`, and decimal otherwise. `nil` for other values, or past 128 bits.
  /// https://webidl.spec.whatwg.org/#idl-constants
  public var integerValue: Int128? {
    guard case .integer(let text) = self else { return nil }
    let isNegative = text.hasPrefix("-")
    var digits = Substring(isNegative ? String(text.dropFirst()) : text)
    var radix = 10
    if digits.hasPrefix("0x") || digits.hasPrefix("0X") {
      radix = 16
      digits = digits.dropFirst(2)
    } else if digits.hasPrefix("0") && digits.count > 1 {
      radix = 8
      digits = digits.dropFirst()
    }
    guard let magnitude = Int128(digits, radix: radix) else { return nil }
    return isNegative ? -magnitude : magnitude
  }
}

extension IDLPrimitiveType {
  /// Whether `value` lies in the type's range, as given in https://webidl.spec.whatwg.org/#idl-types.
  /// Floating point types and `bigint` take any integer.
  func contains(_ value: Int128) -> Bool {
    switch self {
    case .byte: (-128...127).contains(value)
    case .octet: (0...255).contains(value)
    case .short: (-32_768...32_767).contains(value)
    case .unsignedShort: (0...65_535).contains(value)
    case .long: (Int128(Int32.min)...Int128(Int32.max)).contains(value)
    case .unsignedLong: (0...Int128(UInt32.max)).contains(value)
    case .longLong: (Int128(Int64.min)...Int128(Int64.max)).contains(value)
    case .unsignedLongLong: (0...Int128(UInt64.max)).contains(value)
    case .bigint, .boolean, .double, .float, .unrestrictedDouble, .unrestrictedFloat: true
    }
  }
}
