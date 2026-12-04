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

  /// The extended attribute, with `.unrecognized` as its value when it matches no syntax.
  mutating func classify() -> IDLExtendedAttribute {
    let location = tokens[0].location
    guard tokens[0].kind == .identifier else {
      return IDLExtendedAttribute(
        name: tokens[0].text, value: .unrecognized(tokens.map(\.text)), location: location)
    }
    let name = GrammarParser.identifierValue(parser.advance().text)
    do throws(IDLSyntaxError) {
      let value = try parseValue()
      guard parser.isAtEnd else { throw parser.unexpected(expected: "the end") }
      return IDLExtendedAttribute(name: name, value: value, location: location)
    } catch {
      return IDLExtendedAttribute(
        name: name, value: .unrecognized(tokens.map(\.text)), location: location)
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
