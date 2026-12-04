/// Sorts the tokens of one extended attribute into the syntax they match.
///
/// https://webidl.spec.whatwg.org/#idl-extended-attributes lists the syntaxes, from
/// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeNoArgs to
/// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeNamedArgList.
struct ExtendedAttributeClassifier {
  private let tokens: [Token]
  private var parser: GrammarParser

  /// - Parameter tokens: The tokens of one extended attribute, at least one.
  init(tokens: [Token]) {
    self.tokens = tokens
    let last = tokens[tokens.count - 1]
    let end = Token(kind: .endOfFile, text: "", location: last.location)
    self.parser = GrammarParser(tokens: tokens + [end])
  }

  /// The errors in extended attributes nested in this one's arguments.
  var nestedDiagnostics: [IDLDiagnostic] { parser.diagnostics }

  /// The extended attribute, and when it matches no syntax, an `.unrecognized` value and the
  /// error that says where it stops matching.
  mutating func classify() -> (IDLExtendedAttribute, IDLSyntaxError?) {
    let location = tokens[0].location
    let unrecognized = IDLExtendedAttribute.Value.unrecognized(tokens.map(\.text))
    guard tokens[0].kind == .identifier else {
      let error = parser.unexpected(expected: "the name of an extended attribute")
      return (
        IDLExtendedAttribute(name: tokens[0].text, value: unrecognized, location: location), error
      )
    }
    let name = GrammarParser.identifierValue(parser.advance().text)
    do throws(IDLSyntaxError) {
      let value = try parseValue()
      guard parser.isAtEnd else {
        throw parser.unexpected(expected: "the end of the extended attribute")
      }
      return (IDLExtendedAttribute(name: name, value: value, location: location), nil)
    } catch {
      let syntaxError = IDLSyntaxError(
        message: "[\(name)] matches no extended attribute syntax: \(error.message)",
        location: error.location)
      return (
        IDLExtendedAttribute(name: name, value: unrecognized, location: location), syntaxError
      )
    }
  }

  private mutating func parseValue() throws(IDLSyntaxError) -> IDLExtendedAttribute.Value {
    if parser.isAtEnd {
      return .none
    }
    if parser.consume("(") {
      let arguments = try parser.parseArgumentList()
      try parser.expect(")")
      return .argumentList(arguments)
    }
    try parser.expect("=")
    switch parser.current.kind {
    case .decimal: return .decimal(parser.advance().text)
    case .identifier: return try parseIdentifierOrNamedArgumentList()
    case .integer: return .integer(parser.advance().text)
    case .string: return .string(GrammarParser.stringValue(parser.advance().text))
    default: break
    }
    if parser.consume("*") {
      return .wildcard
    }
    try parser.expect("(")
    let value = try parseList()
    try parser.expect(")")
    return value
  }

  /// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeIdent
  /// and https://webidl.spec.whatwg.org/#prod-ExtendedAttributeNamedArgList
  private mutating func parseIdentifierOrNamedArgumentList()
    throws(IDLSyntaxError) -> IDLExtendedAttribute.Value
  {
    let identifier = try parser.expectIdentifier()
    guard parser.consume("(") else { return .identifier(identifier) }
    let arguments = try parser.parseArgumentList()
    try parser.expect(")")
    return .namedArgumentList(name: identifier, arguments: arguments)
  }

  /// https://webidl.spec.whatwg.org/#prod-IdentifierList
  /// and https://webidl.spec.whatwg.org/#prod-IntegerList
  private mutating func parseList() throws(IDLSyntaxError) -> IDLExtendedAttribute.Value {
    if parser.current.kind == .integer {
      var integers = [parser.advance().text]
      while parser.consume(",") {
        guard parser.current.kind == .integer else {
          throw parser.unexpected(expected: "an integer")
        }
        integers.append(parser.advance().text)
      }
      return .integerList(integers)
    }
    var identifiers = [try parser.expectIdentifier()]
    while parser.consume(",") {
      identifiers.append(try parser.expectIdentifier())
    }
    return .identifierList(identifiers)
  }
}
