import JSLexer

/// Class declarations and expressions, and their elements.
extension JSParser {
  /// A class. `token` is `class`, or the `@` of its decorators. All of a class is strict mode code.
  ///
  /// - Parameter allowsMissingName: true after `export default`, where a declaration needs no name.
  mutating func parseClass(
    isDeclaration: Bool, allowsMissingName: Bool = false
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let decorators = try parseDecorators()
    try expectKeyword(.class)
    let outerContext = context
    context.insert(.strict)
    var name: JSNodeID?
    if case .identifierName = token.kind, !isKeyword(.extends) {
      let identifier = try parseBindingIdentifier()
      name = identifier
      if isDeclaration, let nameID = identifierName(of: identifier) {
        try declare(nameID, as: .lexical, at: self.start(of: identifier))
      }
    } else if isDeclaration, !allowsMissingName {
      throw unexpectedToken()
    }
    let superclass = try eatKeyword(.extends) ? try parseLeftHandSide() : nil
    let body = try parseClassBody(isDerived: superclass != nil)
    context = outerContext
    let parts = JSClass(name: name, superclass: superclass, body: body)
    let node = makeNode(
      isDeclaration ? .classDeclaration(parts) : .classExpression(parts), from: start)
    tree.setDecorators(decorators, of: node)
    return node
  }

  private mutating func parseClassBody(isDerived: Bool) throws(JSSyntaxError) -> JSNodeList {
    try expect(.leftBrace)
    classes.append(JSParserClassState(isDerived: isDerived))
    let mark = scratch.count
    while !isPunctuator(.rightBrace) {
      if try eat(.semicolon) { continue }
      scratch.append(try parseClassElement())
    }
    try advance()
    try finishClassPrivateNames()
    return finishList(from: mark)
  }

  /// ClassElement: a method, an accessor, a field, or a static block. All but a static block and
  /// the constructor may have decorators.
  private mutating func parseClassElement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let decorators = try parseDecorators()
    var flags: JSClassElementFlags = []
    if isKeyword(.static), isStaticModifier {
      try advance()
      if isPunctuator(.leftBrace) {
        guard decorators.isEmpty else { throw syntaxError("A static block cannot be decorated") }
        return try parseStaticBlock(from: start)
      }
      flags.insert(.isStatic)
    }
    if isAutoAccessorModifier {
      let element = try parseAutoAccessor(flags: flags, from: start)
      tree.setDecorators(decorators, of: element)
      return element
    }
    // A method's range is its MethodDefinition, without decorators or `static`: the source
    // text Function.prototype.toString gives.
    let methodStart = startOffset
    let modifiers = try parseMethodModifiers()
    let key = try parsePropertyKey(allowsPrivateNames: true)
    if key.isComputed { flags.insert(.computed) }
    let element: JSNodeID
    if !modifiers.isPlain || isPunctuator(.leftParenthesis) {
      element = try parseClassMethod(
        key: key, modifiers: modifiers, flags: flags, from: methodStart)
      if case .methodDefinition(_, _, .constructor, _) = kind(of: element), !decorators.isEmpty {
        throw syntaxError("A constructor cannot be decorated", at: start)
      }
    } else {
      element = try parseClassField(key: key, flags: flags, from: start)
    }
    tree.setDecorators(decorators, of: element)
    return element
  }

  /// Whether `token`, which is `static`, is the modifier and not an element named `static`.
  private var isStaticModifier: Bool {
    switch peekToken()?.kind {
    case .punctuator(.assign), .punctuator(.leftParenthesis), .punctuator(.rightBrace),
      .punctuator(.semicolon), .endOfFile, nil:
      false
    default:
      true
    }
  }

  /// Whether `token` is the `accessor` of an auto-accessor (the decorators proposal's
  /// FieldDefinition: `accessor [no LineTerminator here] ClassElementName Initializer?`), not an
  /// element named `accessor`.
  private var isAutoAccessorModifier: Bool {
    guard case .identifierName(let name) = token.kind, name.name == "accessor",
      !name.containsEscape, let next = peekToken(), !next.isPrecededByLineTerminator
    else { return false }
    return Self.startsPropertyName(next)
  }

  /// An auto-accessor field. `token` is `accessor`.
  private mutating func parseAutoAccessor(
    flags elementFlags: JSClassElementFlags, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    var flags = elementFlags
    flags.insert(.isAutoAccessor)
    let key = try parsePropertyKey(allowsPrivateNames: true)
    if key.isComputed { flags.insert(.computed) }
    if isPunctuator(.leftParenthesis) { throw syntaxError("An auto-accessor cannot be a method") }
    return try parseClassField(key: key, flags: flags, from: start)
  }

  private mutating func parseClassMethod(
    key: JSPropertyKey, modifiers: JSMethodModifiers, flags: JSClassElementFlags, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    let isStatic = flags.contains(.isStatic)
    var kind: JSMethodKind
    var role: JSFunctionRole
    switch modifiers.accessor {
    case .getter: (kind, role) = (.getter, .getter)
    case .none: (kind, role) = (.method, .method)
    case .setter: (kind, role) = (.setter, .setter)
    }
    if !isStatic, key.name == wellKnownNames.constructor, !key.isComputed {
      guard modifiers.isPlain else {
        throw syntaxError("A constructor cannot be an accessor, a generator, or async", at: start)
      }
      let last = classes.count - 1
      if classes[last].hasConstructor {
        throw syntaxError("A class has at most one constructor", at: start)
      }
      classes[last].hasConstructor = true
      kind = .constructor
      role = classes[last].isDerived ? .derivedConstructor : .constructor
    }
    if isStatic, key.name == wellKnownNames.prototype, !key.isComputed {
      throw syntaxError("A static method cannot be named 'prototype'", at: start)
    }
    try declarePrivateName(key, accessor: modifiers.accessor, isStatic: isStatic)
    let value = try parseMethodFunction(modifiers: modifiers, role: role)
    let node = JSNodeKind.methodDefinition(key: key.node, value: value, kind: kind, flags: flags)
    return makeNode(node, from: start)
  }

  private mutating func parseClassField(
    key: JSPropertyKey, flags: JSClassElementFlags, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    let isStatic = flags.contains(.isStatic)
    if !key.isComputed {
      if key.name == wellKnownNames.constructor {
        throw syntaxError("A field cannot be named 'constructor'", at: start)
      }
      if isStatic, key.name == wellKnownNames.prototype {
        throw syntaxError("A static field cannot be named 'prototype'", at: start)
      }
    }
    try declarePrivateName(key, accessor: .none, isStatic: isStatic)
    var value: JSNodeID?
    if try eat(.assign) {
      let state = enterFunction(
        context: [.forbidArguments, .newTarget, .strict, .superProperty])
      pushScope(.function)
      value = try parseAssignment()
      popScope()
      leaveFunction(state)
    }
    try consumeSemicolon()
    return makeNode(.propertyDefinition(key: key.node, value: value, flags: flags), from: start)
  }

  /// `static { statements }`. `static` has been consumed.
  private mutating func parseStaticBlock(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    let state = enterFunction(
      context: [.forbidArguments, .newTarget, .staticBlock, .strict, .superProperty])
    pushScope(.function)
    try advance()
    let mark = scratch.count
    while !isPunctuator(.rightBrace) {
      scratch.append(try parseStatementListItem())
    }
    try advance()
    popScope()
    leaveFunction(state)
    return makeNode(.staticBlock(body: finishList(from: mark)), from: start)
  }
}
