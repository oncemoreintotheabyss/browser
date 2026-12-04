import JSLexer

/// BindingPattern and its parts: the patterns of declarations and parameters, which are parsed as
/// patterns from the start.
extension JSParser {
  /// A BindingIdentifier or a BindingPattern.
  mutating func parseBindingTarget() throws(JSSyntaxError) -> JSNodeID {
    try checkStackDepth()
    switch punctuator {
    case .leftBracket: return try parseArrayBindingPattern()
    case .leftBrace: return try parseObjectBindingPattern()
    default: return try parseBindingIdentifier()
    }
  }

  /// BindingElement: a target with an optional default.
  mutating func parseBindingElement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let target = try parseBindingTarget()
    guard try eat(.assign) else { return target }
    let initializer = try parseAssignmentAllowingIn()
    return makeNode(.assignmentPattern(left: target, right: initializer), from: start)
  }

  private mutating func parseArrayBindingPattern() throws(JSSyntaxError) -> JSNodeID {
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
        let argument = try parseBindingTarget()
        scratch.append(makeNode(.restElement(argument: argument), from: elementStart))
        break
      }
      scratch.append(try parseBindingElement())
      if !isPunctuator(.rightBracket) {
        try expect(.comma)
      }
    }
    try expect(.rightBracket)
    return makeNode(.arrayPattern(elements: finishList(from: mark)), from: start)
  }

  private mutating func parseObjectBindingPattern() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let mark = scratch.count
    while !isPunctuator(.rightBrace) {
      let propertyStart = startOffset
      if try eat(.ellipsis) {
        let argument = try parseBindingIdentifier()
        scratch.append(makeNode(.restElement(argument: argument), from: propertyStart))
        break
      }
      scratch.append(try parseBindingProperty())
      if !isPunctuator(.rightBrace) {
        try expect(.comma)
      }
    }
    try expect(.rightBrace)
    return makeNode(.objectPattern(properties: finishList(from: mark)), from: start)
  }

  /// BindingProperty: `key: element`, `name`, or `name = initializer`.
  private mutating func parseBindingProperty() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let key = try parsePropertyKey()
    var flags: JSPropertyFlags = key.isComputed ? .computed : []
    let value: JSNodeID
    if try eat(.colon) {
      value = try parseBindingElement()
    } else {
      flags.insert(.shorthand)
      value = try parseShorthandBinding(for: key)
    }
    let kind = JSNodeKind.property(key: key.node, value: value, kind: .initializer, flags: flags)
    return makeNode(kind, from: start)
  }

  private mutating func parseShorthandBinding(
    for key: JSPropertyKey
  ) throws(JSSyntaxError) -> JSNodeID {
    guard let name = key.identifierName, let nameID = key.name else { throw unexpectedToken() }
    try checkIdentifier(name, at: key.start)
    try checkBindingName(nameID, at: key.start)
    let identifier = tree.append(
      JSNode(kind: .identifier(name: nameID), range: tree[key.node].range))
    guard try eat(.assign) else { return identifier }
    let initializer = try parseAssignmentAllowingIn()
    return makeNode(.assignmentPattern(left: identifier, right: initializer), from: key.start)
  }

  // MARK: Bound names

  /// Declares every name `pattern` binds.
  ///
  /// - Parameter forbidsLet: whether binding the name `let` is an error, as in `let` and `const`.
  mutating func declareBoundNames(
    of pattern: JSNodeID, as bindingKind: JSParserBindingKind, forbidsLet: Bool = false
  ) throws(JSSyntaxError) {
    switch kind(of: pattern) {
    case .identifier(let name):
      let offset = start(of: pattern)
      if forbidsLet, tree.name(name) == "let" {
        throw syntaxError("'let' cannot be declared by a lexical declaration", at: offset)
      }
      try declare(name, as: bindingKind, at: offset)
    case .arrayPattern(let children), .objectPattern(let children):
      for child in tree[children] {
        try declareBoundNames(of: child, as: bindingKind, forbidsLet: forbidsLet)
      }
    case .assignmentPattern(let child, _), .property(_, let child, _, _), .restElement(let child):
      try declareBoundNames(of: child, as: bindingKind, forbidsLet: forbidsLet)
    default:
      break
    }
  }

  /// Adds the `identifier` nodes `pattern` binds to `names`, in source order.
  func collectBoundNames(of pattern: JSNodeID, into names: inout [JSNodeID]) {
    switch kind(of: pattern) {
    case .identifier:
      names.append(pattern)
    case .arrayPattern(let children), .objectPattern(let children):
      for child in tree[children] {
        collectBoundNames(of: child, into: &names)
      }
    case .assignmentPattern(let child, _), .property(_, let child, _, _), .restElement(let child):
      collectBoundNames(of: child, into: &names)
    default:
      break
    }
  }
}
