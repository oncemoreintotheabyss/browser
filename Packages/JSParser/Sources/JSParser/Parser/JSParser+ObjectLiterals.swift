import JSLexer

/// A property key as parsed, with what the early errors need to know about how it was written.
struct JSPropertyKey {
  var node: JSNodeID

  var isComputed = false

  /// The word, if the key is a plain identifier name: only such a key can be a shorthand property.
  var identifierName: JSIdentifierName?

  /// The key's value if it is a name or a string that is a valid name; nil for other keys.
  var name: JSNameID?

  var start: Int
}

/// The words in front of a method's name.
struct JSMethodModifiers {
  enum Accessor {
    case getter
    case none
    case setter
  }

  var accessor = Accessor.none

  var isAsync = false

  var isGenerator = false

  var isPlain: Bool { accessor == .none && !isAsync && !isGenerator }
}

/// Array literals, object literals, and the property keys and method prefixes classes share.
extension JSParser {
  mutating func parseArrayLiteral() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let mark = scratch.count
    while !isPunctuator(.rightBracket) {
      let elementStart = startOffset
      if try eat(.comma) {
        scratch.append(makeNode(.elision, from: elementStart))
        continue
      }
      if try eat(.ellipsis) {
        let argument = try parseAssignmentAllowingIn(propagatesCover: true)
        scratch.append(makeNode(.spreadElement(argument: argument), from: elementStart))
        notePatternErrorIfCommaFollows()
      } else {
        scratch.append(try parseAssignmentAllowingIn(propagatesCover: true))
      }
      if !isPunctuator(.rightBracket) {
        try expect(.comma)
      }
    }
    try expect(.rightBracket)
    return makeNode(.arrayExpression(elements: finishList(from: mark)), from: start)
  }

  /// A spread element followed by a comma is fine in a literal and an error in a pattern.
  private mutating func notePatternErrorIfCommaFollows() {
    if isPunctuator(.comma), cover.patternErrorOffset == nil {
      cover.patternErrorOffset = startOffset
    }
  }

  mutating func parseObjectLiteral() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let mark = scratch.count
    var hasProto = false
    while !isPunctuator(.rightBrace) {
      scratch.append(try parsePropertyDefinition(hasProto: &hasProto))
      if !isPunctuator(.rightBrace) {
        try expect(.comma)
      }
    }
    try expect(.rightBrace)
    return makeNode(.objectExpression(properties: finishList(from: mark)), from: start)
  }

  /// PropertyDefinition: one member of an object literal.
  private mutating func parsePropertyDefinition(
    hasProto: inout Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if try eat(.ellipsis) {
      let argument = try parseAssignmentAllowingIn(propagatesCover: true)
      let spread = makeNode(.spreadElement(argument: argument), from: start)
      notePatternErrorIfCommaFollows()
      return spread
    }
    let modifiers = try parseMethodModifiers()
    let key = try parsePropertyKey()
    if !modifiers.isPlain || isPunctuator(.leftParenthesis) {
      return try parseObjectMethod(key: key, modifiers: modifiers, from: start)
    }
    var flags: JSPropertyFlags = key.isComputed ? .computed : []
    let value: JSNodeID
    if try eat(.colon) {
      value = try parseAssignmentAllowingIn(propagatesCover: true)
      if !key.isComputed, key.name == wellKnownNames.proto {
        if hasProto {
          noteExpressionError(at: key.start)
        }
        hasProto = true
      }
    } else {
      flags.insert(.shorthand)
      value = try parseShorthandValue(for: key)
    }
    let kind = JSNodeKind.property(key: key.node, value: value, kind: .initializer, flags: flags)
    return makeNode(kind, from: start)
  }

  mutating func noteExpressionError(at offset: Int) {
    if cover.expressionErrorOffset == nil {
      cover.expressionErrorOffset = offset
    }
  }

  /// The value of `{ name }` or `{ name = initializer }`: the second is only valid as a pattern.
  private mutating func parseShorthandValue(for key: JSPropertyKey) throws(JSSyntaxError)
    -> JSNodeID
  {
    guard let name = key.identifierName, let nameID = key.name else { throw unexpectedToken() }
    try checkIdentifier(name, at: key.start)
    if nameID == wellKnownNames.arguments, context.contains(.forbidArguments) {
      throw syntaxError(
        "'arguments' is not allowed in a class field or static block", at: key.start)
    }
    if nameID == wellKnownNames.await {
      lastAwaitIdentifierOffset = key.start
    }
    let identifier = tree.append(
      JSNode(kind: .identifier(name: nameID), range: tree[key.node].range))
    guard isPunctuator(.assign) else { return identifier }
    noteExpressionError(at: startOffset)
    try advance()
    let initializer = try parseAssignmentAllowingIn()
    return makeNode(.assignmentPattern(left: identifier, right: initializer), from: key.start)
  }

  private mutating func parseObjectMethod(
    key: JSPropertyKey, modifiers: JSMethodModifiers, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    var flags: JSPropertyFlags = key.isComputed ? .computed : []
    let kind: JSPropertyKind
    let role: JSFunctionRole
    switch modifiers.accessor {
    case .getter: (kind, role) = (.getter, .getter)
    case .setter: (kind, role) = (.setter, .setter)
    case .none:
      (kind, role) = (.initializer, .method)
      flags.insert(.method)
    }
    let value = try parseMethodFunction(modifiers: modifiers, role: role)
    return makeNode(.property(key: key.node, value: value, kind: kind, flags: flags), from: start)
  }

  /// `async`, `*`, `get`, and `set` in front of a method name. Each is a modifier only if a property
  /// name follows; otherwise it is the name.
  mutating func parseMethodModifiers() throws(JSSyntaxError) -> JSMethodModifiers {
    var modifiers = JSMethodModifiers()
    if isKeyword(.async), let next = peekToken(), !next.isPrecededByLineTerminator,
      Self.startsPropertyName(next) || next.kind == .punctuator(.multiply)
    {
      try advance()
      modifiers.isAsync = true
    }
    if try eat(.multiply) {
      modifiers.isGenerator = true
      return modifiers
    }
    guard !modifiers.isAsync, let keyword, keyword == .get || keyword == .set,
      let next = peekToken(), Self.startsPropertyName(next)
    else { return modifiers }
    try advance()
    modifiers.accessor = keyword == .get ? .getter : .setter
    return modifiers
  }

  private static func startsPropertyName(_ token: JSToken) -> Bool {
    switch token.kind {
    case .identifierName, .numericLiteral, .privateIdentifier, .stringLiteral: true
    case .punctuator(.leftBracket): true
    default: false
    }
  }

  /// PropertyName (or, in a class, ClassElementName): a word, a string, a number, `[expression]`,
  /// or `#name`.
  mutating func parsePropertyKey(
    allowsPrivateNames: Bool = false
  ) throws(JSSyntaxError) -> JSPropertyKey {
    let start = startOffset
    switch token.kind {
    case .identifierName(let name):
      let node = try parseIdentifierName()
      return JSPropertyKey(
        node: node, identifierName: name, name: identifierName(of: node), start: start)
    case .stringLiteral(let literal):
      let node = try parseLiteralPropertyKey()
      let name = String(decoding: literal.value, as: UTF16.self)
      return JSPropertyKey(node: node, name: nameIDs[name], start: start)
    case .numericLiteral:
      return JSPropertyKey(node: try parseLiteralPropertyKey(), start: start)
    case .punctuator(.leftBracket):
      try advance()
      let node = try parseAssignmentAllowingIn()
      try expect(.rightBracket)
      return JSPropertyKey(node: node, isComputed: true, start: start)
    case .privateIdentifier where allowsPrivateNames:
      return JSPropertyKey(node: try parsePrivateNameDeclaration(), start: start)
    default:
      throw unexpectedToken()
    }
  }
}
