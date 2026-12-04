import JSLexer

/// Identifiers, and the words that may not be one.
extension JSParser {
  /// Whether `await` is reserved here: in a Module, an async function, or a class static block.
  var isAwaitReserved: Bool {
    isModule || context.contains(.await) || context.contains(.staticBlock)
  }

  /// Whether `yield` is reserved here: in a generator or in strict mode code.
  var isYieldReserved: Bool {
    isStrict || context.contains(.yield)
  }

  /// Whether `token` can be an identifier here, without regard to strict mode: it is an identifier
  /// name that is not an always-reserved word.
  var isIdentifierStart: Bool {
    guard case .identifierName(let name) = token.kind else { return false }
    return name.keyword?.reservation != .always
  }

  /// - Throws: if `name` is a reserved word at this position.
  func checkIdentifier(_ name: JSIdentifierName, at offset: Int) throws(JSSyntaxError) {
    guard let keyword = name.keyword else { return }
    let isReserved: Bool
    switch keyword {
    case .await: isReserved = isAwaitReserved
    case .yield: isReserved = isYieldReserved
    default:
      switch keyword.reservation {
      case .always: isReserved = true
      case .contextual: isReserved = false
      case .strictMode: isReserved = isStrict
      }
    }
    if isReserved {
      throw syntaxError("Unexpected reserved word", at: offset)
    }
  }

  /// An IdentifierReference or a LabelIdentifier.
  mutating func parseIdentifierReference() throws(JSSyntaxError) -> JSNodeID {
    try parseIdentifier(as: .reference)
  }

  /// A BindingIdentifier.
  mutating func parseBindingIdentifier() throws(JSSyntaxError) -> JSNodeID {
    try parseIdentifier(as: .binding)
  }

  /// A LabelIdentifier: reserved words apply, but a label named `arguments` refers to nothing.
  mutating func parseLabelIdentifier() throws(JSSyntaxError) -> JSNodeID {
    try parseIdentifier(as: .label)
  }

  private enum IdentifierRole {
    case binding
    case label
    case reference
  }

  private mutating func parseIdentifier(as role: IdentifierRole) throws(JSSyntaxError) -> JSNodeID {
    guard case .identifierName(let name) = token.kind else { throw unexpectedToken() }
    let start = startOffset
    try checkIdentifier(name, at: start)
    let nameID = intern(name.name)
    switch role {
    case .binding:
      try checkBindingName(nameID, at: start)
    case .label:
      break
    case .reference:
      if nameID == wellKnownNames.arguments, context.contains(.forbidArguments) {
        throw syntaxError("'arguments' is not allowed in a class field or static block", at: start)
      }
    }
    if nameID == wellKnownNames.await {
      lastAwaitIdentifierOffset = start
    }
    try advance()
    return makeNode(.identifier(name: nameID), from: start)
  }

  /// An IdentifierName: any word, reserved or not, as after `.` or as a property key.
  mutating func parseIdentifierName() throws(JSSyntaxError) -> JSNodeID {
    guard case .identifierName(let name) = token.kind else { throw unexpectedToken() }
    let start = startOffset
    let nameID = intern(name.name)
    try advance()
    return makeNode(.identifier(name: nameID), from: start)
  }

  /// - Throws: in strict mode code, if `nameID` is `eval` or `arguments`.
  func checkBindingName(_ nameID: JSNameID, at offset: Int) throws(JSSyntaxError) {
    guard isStrict else { return }
    if nameID == wellKnownNames.eval || nameID == wellKnownNames.arguments {
      throw syntaxError(
        "'eval' and 'arguments' cannot be bound or assigned in strict mode", at: offset)
    }
  }

  /// Checks a name that was accepted before its function turned out to be strict mode code.
  func checkStrictBindingName(_ nameID: JSNameID, at offset: Int) throws(JSSyntaxError) {
    try checkBindingName(nameID, at: offset)
    guard let keyword = JSKeyword(name: tree.name(nameID)) else { return }
    if keyword == .yield || keyword.reservation == .strictMode {
      throw syntaxError("Unexpected strict mode reserved word", at: offset)
    }
  }

  /// The name of an `identifier` node, or nil for any other node.
  func identifierName(of nodeID: JSNodeID) -> JSNameID? {
    if case .identifier(let name) = kind(of: nodeID) { name } else { nil }
  }
}
