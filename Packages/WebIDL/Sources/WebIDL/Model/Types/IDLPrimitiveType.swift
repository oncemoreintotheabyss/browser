/// The primitive types, each with its IDL spelling as its raw value.
///
/// https://webidl.spec.whatwg.org/#dfn-primitive-type
public enum IDLPrimitiveType: String, Sendable, Codable, Hashable, CaseIterable {
  case bigint
  case boolean
  case byte
  case double
  case float
  case long
  case longLong = "long long"
  case octet
  case short
  case unrestrictedDouble = "unrestricted double"
  case unrestrictedFloat = "unrestricted float"
  case unsignedLong = "unsigned long"
  case unsignedLongLong = "unsigned long long"
  case unsignedShort = "unsigned short"

  /// https://webidl.spec.whatwg.org/#dfn-integer-type
  public var isInteger: Bool {
    switch self {
    case .byte, .long, .longLong, .octet, .short, .unsignedLong, .unsignedLongLong, .unsignedShort:
      true
    case .bigint, .boolean, .double, .float, .unrestrictedDouble, .unrestrictedFloat:
      false
    }
  }

  /// https://webidl.spec.whatwg.org/#dfn-numeric-type
  public var isNumeric: Bool { isInteger || isFloatingPoint }

  private var isFloatingPoint: Bool {
    [.double, .float, .unrestrictedDouble, .unrestrictedFloat].contains(self)
  }
}
