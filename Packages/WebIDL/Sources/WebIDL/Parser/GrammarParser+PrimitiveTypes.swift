/// Primitive types.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-PrimitiveType
  mutating func parsePrimitiveType() throws(IDLSyntaxError) -> IDLPrimitiveType {
    switch current.kind == .symbol ? current.text : "" {
    case "bigint":
      advance()
      return .bigint
    case "boolean":
      advance()
      return .boolean
    case "byte":
      advance()
      return .byte
    case "octet":
      advance()
      return .octet
    case "double", "float", "unrestricted": return try parseUnrestrictedFloatType()
    case "long", "short", "unsigned": return try parseUnsignedIntegerType()
    default: throw unexpected(expected: "a type")
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-UnrestrictedFloatType
  /// and https://webidl.spec.whatwg.org/#prod-FloatType
  private mutating func parseUnrestrictedFloatType() throws(IDLSyntaxError) -> IDLPrimitiveType {
    let isUnrestricted = consume("unrestricted")
    if consume("float") {
      return isUnrestricted ? .unrestrictedFloat : .float
    }
    try expect("double")
    return isUnrestricted ? .unrestrictedDouble : .double
  }

  /// https://webidl.spec.whatwg.org/#prod-UnsignedIntegerType,
  /// https://webidl.spec.whatwg.org/#prod-IntegerType
  /// and https://webidl.spec.whatwg.org/#prod-OptionalLong
  private mutating func parseUnsignedIntegerType() throws(IDLSyntaxError) -> IDLPrimitiveType {
    let isUnsigned = consume("unsigned")
    if consume("short") {
      return isUnsigned ? .unsignedShort : .short
    }
    try expect("long")
    if consume("long") {
      return isUnsigned ? .unsignedLongLong : .longLong
    }
    return isUnsigned ? .unsignedLong : .long
  }
}
