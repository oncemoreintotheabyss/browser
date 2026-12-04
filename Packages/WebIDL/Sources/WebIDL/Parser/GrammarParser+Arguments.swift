/// Argument lists.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-ArgumentNameKeyword
  static let argumentNameKeywords: Set<String> = [
    "attribute",
    "callback",
    "const",
    "constructor",
    "deleter",
    "dictionary",
    "enum",
    "getter",
    "includes",
    "inherit",
    "interface",
    "iterable",
    "maplike",
    "mixin",
    "namespace",
    "partial",
    "readonly",
    "required",
    "setlike",
    "setter",
    "static",
    "stringifier",
    "typedef",
    "unrestricted",
  ]

  /// https://webidl.spec.whatwg.org/#prod-ArgumentList
  /// and https://webidl.spec.whatwg.org/#prod-Arguments
  mutating func parseArgumentList() throws(IDLSyntaxError) -> [IDLArgument] {
    guard !at(")") else { return [] }
    var arguments = [try parseArgument()]
    while consume(",") {
      arguments.append(try parseArgument())
    }
    return arguments
  }

  /// https://webidl.spec.whatwg.org/#prod-Argument
  /// and https://webidl.spec.whatwg.org/#prod-ArgumentRest
  private mutating func parseArgument() throws(IDLSyntaxError) -> IDLArgument {
    let extendedAttributes = try parseExtendedAttributeList()
    if consume("optional") {
      let type = try parseTypeWithExtendedAttributes()
      let location = current.location
      let name = try parseArgumentName()
      let defaultValue = try parseDefault()
      return IDLArgument(
        name: name,
        type: type,
        isOptional: true,
        defaultValue: defaultValue,
        extendedAttributes: extendedAttributes,
        location: location
      )
    }
    let type = try parseType()
    // https://webidl.spec.whatwg.org/#prod-Ellipsis
    let isVariadic = consume("...")
    let location = current.location
    let name = try parseArgumentName()
    return IDLArgument(
      name: name,
      type: type,
      isVariadic: isVariadic,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-ArgumentName
  private mutating func parseArgumentName() throws(IDLSyntaxError) -> String {
    if current.kind == .symbol && Self.argumentNameKeywords.contains(current.text) {
      return advance().text
    }
    return try expectIdentifier()
  }

  /// https://webidl.spec.whatwg.org/#prod-Default
  mutating func parseDefault() throws(IDLSyntaxError) -> IDLDefaultValue? {
    guard consume("=") else { return nil }
    return try parseDefaultValue()
  }

  /// https://webidl.spec.whatwg.org/#prod-DefaultValue
  private mutating func parseDefaultValue() throws(IDLSyntaxError) -> IDLDefaultValue {
    if current.kind == .string {
      return .string(Self.stringValue(advance().text))
    }
    if consume("[") {
      try expect("]")
      return .emptySequence
    }
    if consume("{") {
      try expect("}")
      return .emptyDictionary
    }
    if consume("null") {
      return .null
    }
    if consume("undefined") {
      return .undefined
    }
    return .constant(try parseConstValue())
  }

  /// https://webidl.spec.whatwg.org/#prod-ConstValue,
  /// https://webidl.spec.whatwg.org/#prod-BooleanLiteral
  /// and https://webidl.spec.whatwg.org/#prod-FloatLiteral
  mutating func parseConstValue() throws(IDLSyntaxError) -> IDLConstantValue {
    switch current.kind {
    case .decimal: return .decimal(advance().text)
    case .integer: return .integer(advance().text)
    default: break
    }
    if consume("true") {
      return .boolean(true)
    }
    if consume("false") {
      return .boolean(false)
    }
    if consume("Infinity") {
      return .infinity(isNegative: false)
    }
    if consume("-Infinity") {
      return .infinity(isNegative: true)
    }
    if consume("NaN") {
      return .notANumber
    }
    throw unexpected(expected: "a value")
  }

  /// The value of a `string` terminal: its text without the quotes.
  static func stringValue(_ text: String) -> String {
    String(text.dropFirst().dropLast())
  }
}
