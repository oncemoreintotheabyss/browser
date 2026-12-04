import JSLexer

/// What a function is for, which decides what `super` may do in it and how many parameters it takes.
enum JSFunctionRole {
  case constructor
  case derivedConstructor
  case getter
  case method
  case plain
  case setter
}

/// What the parser sets aside while it is inside a function, and takes back when it leaves.
struct JSParserFunctionState {
  var context: JSParserContext
  var labels: [JSParserLabel]
  var breakableDepth: Int
  var iterationDepth: Int
  var lastYieldOffset: Int
  var lastAwaitOffset: Int
  var lastAwaitIdentifierOffset: Int
}

/// Function declarations, function expressions, methods, and arrow functions.
extension JSParser {
  mutating func enterFunction(context newContext: JSParserContext) -> JSParserFunctionState {
    let state = JSParserFunctionState(
      context: context,
      labels: labels,
      breakableDepth: breakableDepth,
      iterationDepth: iterationDepth,
      lastYieldOffset: lastYieldOffset,
      lastAwaitOffset: lastAwaitOffset,
      lastAwaitIdentifierOffset: lastAwaitIdentifierOffset
    )
    context = newContext
    labels = []
    breakableDepth = 0
    iterationDepth = 0
    return state
  }

  mutating func leaveFunction(_ state: JSParserFunctionState) {
    context = state.context
    labels = state.labels
    breakableDepth = state.breakableDepth
    iterationDepth = state.iterationDepth
    lastYieldOffset = state.lastYieldOffset
    lastAwaitOffset = state.lastAwaitOffset
    lastAwaitIdentifierOffset = state.lastAwaitIdentifierOffset
  }

  private func functionContext(
    isAsync: Bool, isGenerator: Bool, role: JSFunctionRole
  ) -> JSParserContext {
    var functionContext: JSParserContext = [.newTarget, .return]
    if isStrict { functionContext.insert(.strict) }
    if isAsync { functionContext.insert(.await) }
    if isGenerator { functionContext.insert(.yield) }
    switch role {
    case .plain: break
    case .derivedConstructor: functionContext.formUnion([.superCall, .superProperty])
    case .constructor, .getter, .method, .setter: functionContext.insert(.superProperty)
    }
    return functionContext
  }

  /// A function declaration. `token` is `function`, or `async` if `isAsync`.
  ///
  /// - Parameter allowsMissingName: true after `export default`, where the name is optional.
  mutating func parseFunctionDeclaration(
    isAsync: Bool = false, allowsMissingName: Bool = false, allowsGenerator: Bool = true
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if isAsync { try advance() }
    try advance()
    let isGenerator = try eat(.multiply)
    if isGenerator || isAsync, !allowsGenerator { throw unexpectedToken() }
    var name: JSNodeID?
    if !allowsMissingName || !isPunctuator(.leftParenthesis) {
      let identifier = try parseBindingIdentifier()
      name = identifier
      if let nameID = identifierName(of: identifier) {
        let bindingKind = functionBindingKind(isAsync: isAsync, isGenerator: isGenerator)
        try declare(nameID, as: bindingKind, at: self.start(of: identifier))
      }
    }
    let function = try parseFunctionRest(
      name: name, isAsync: isAsync, isGenerator: isGenerator, role: .plain)
    return makeNode(.functionDeclaration(function), from: start)
  }

  /// How a function declaration binds its name: like `var` at the top of a function or Script, and
  /// lexically in a block, where only sloppy mode plain functions may repeat.
  private func functionBindingKind(isAsync: Bool, isGenerator: Bool) -> JSParserBindingKind {
    guard isStrict || isAsync || isGenerator else { return .function }
    return scopes.last?.treatsFunctionsAsVariables == true ? .variable : .lexical
  }

  /// A function expression. `token` is `function`; `async` has been consumed if `isAsync`.
  mutating func parseFunctionExpression(
    from start: Int, isAsync: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    let isGenerator = try eat(.multiply)
    var name: JSNodeID?
    if !isPunctuator(.leftParenthesis) {
      let outerContext = context
      context.subtract([.await, .staticBlock, .yield])
      if isAsync { context.insert(.await) }
      if isGenerator { context.insert(.yield) }
      name = try parseBindingIdentifier()
      context = outerContext
    }
    let function = try parseFunctionRest(
      name: name, isAsync: isAsync, isGenerator: isGenerator, role: .plain)
    return makeNode(.functionExpression(function), from: start)
  }

  /// The `functionExpression` of a method: its parameters and body.
  mutating func parseMethodFunction(
    modifiers: JSMethodModifiers, role: JSFunctionRole
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let function = try parseFunctionRest(
      name: nil, isAsync: modifiers.isAsync, isGenerator: modifiers.isGenerator, role: role)
    return makeNode(.functionExpression(function), from: start)
  }

  /// The parameters and body of any function but an arrow function.
  private mutating func parseFunctionRest(
    name: JSNodeID?, isAsync: Bool, isGenerator: Bool, role: JSFunctionRole
  ) throws(JSSyntaxError) -> JSFunction {
    let state = enterFunction(
      context: functionContext(isAsync: isAsync, isGenerator: isGenerator, role: role))
    let mark = scratch.count
    let isSimple = try parseFormalParameters()
    try checkParameterCount(scratch.count - mark, isSimple: isSimple, role: role)
    let body = try parseFunctionBody(
      name: name, parameterMark: mark, isSimple: isSimple, allowsDuplicates: role == .plain)
    var flags: JSFunctionFlags = []
    if isAsync { flags.insert(.async) }
    if isGenerator { flags.insert(.generator) }
    if isSimple { flags.insert(.simpleParameters) }
    if isStrict { flags.insert(.strict) }
    let parameters = finishList(from: mark)
    leaveFunction(state)
    return JSFunction(name: name, parameters: parameters, body: body, flags: flags)
  }

  private func checkParameterCount(
    _ count: Int, isSimple: Bool, role: JSFunctionRole
  ) throws(JSSyntaxError) {
    switch role {
    case .getter where count != 0:
      throw syntaxError("A getter has no parameters", at: previousEndOffset)
    case .setter where count != 1 || isRestElement(scratch[scratch.count - 1]):
      throw syntaxError("A setter has exactly one parameter", at: previousEndOffset)
    default:
      break
    }
  }

  private func isRestElement(_ nodeID: JSNodeID) -> Bool {
    if case .restElement = kind(of: nodeID) { true } else { false }
  }

  /// FormalParameters, pushed on `scratch`.
  ///
  /// - Returns: whether the list is simple: plain names only.
  private mutating func parseFormalParameters() throws(JSSyntaxError) -> Bool {
    try expect(.leftParenthesis)
    context.insert(.parameters)
    var isSimple = true
    while !isPunctuator(.rightParenthesis) {
      let start = startOffset
      if try eat(.ellipsis) {
        let argument = try parseBindingTarget()
        scratch.append(makeNode(.restElement(argument: argument), from: start))
        isSimple = false
        break
      }
      let element = try parseBindingElement()
      if identifierName(of: element) == nil { isSimple = false }
      scratch.append(element)
      guard try eat(.comma) else { break }
    }
    try expect(.rightParenthesis)
    context.remove(.parameters)
    return isSimple
  }

  /// FunctionBody in braces. The parameters, on `scratch` from `parameterMark`, are declared once
  /// the directive prologue has said whether the function is strict mode code.
  private mutating func parseFunctionBody(
    name: JSNodeID?, parameterMark: Int, isSimple: Bool, allowsDuplicates: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try expect(.leftBrace)
    pushScope(.function)
    let wasStrict = isStrict
    let mark = scratch.count
    let hasUseStrict = try parseDirectivePrologue()
    if hasUseStrict, !isSimple {
      throw syntaxError("'use strict' is not allowed with non-simple parameters", at: start)
    }
    let becameStrict = hasUseStrict && !wasStrict
    if becameStrict, let name, let nameID = identifierName(of: name) {
      try checkStrictBindingName(nameID, at: self.start(of: name))
    }
    try declareParameters(
      parameterMark..<mark, becameStrict: becameStrict,
      allowsDuplicates: allowsDuplicates && isSimple && !isStrict)
    while !isPunctuator(.rightBrace) {
      scratch.append(try parseStatementListItem())
    }
    try advance()
    popScope()
    return makeNode(.blockStatement(body: finishList(from: mark)), from: start)
  }

  /// Declares the names the parameters bind, and checks the ones that need the body's strictness.
  private mutating func declareParameters(
    _ range: Range<Int>, becameStrict: Bool, allowsDuplicates: Bool
  ) throws(JSSyntaxError) {
    guard !range.isEmpty else { return }
    var names: [JSNodeID] = []
    for parameter in scratch[range] {
      collectBoundNames(of: parameter, into: &names)
    }
    var seen: Set<JSNameID> = []
    for nameNode in names {
      guard let nameID = identifierName(of: nameNode) else { continue }
      let offset = start(of: nameNode)
      if becameStrict {
        try checkStrictBindingName(nameID, at: offset)
      }
      if !seen.insert(nameID).inserted, !allowsDuplicates {
        throw syntaxError("Duplicate parameter name", at: offset)
      }
      try declare(nameID, as: .variable, at: offset)
    }
  }

  /// The rest of an arrow function whose parameters are on `scratch` from `parameterMark`, already
  /// reinterpreted as binding patterns. `token` is `=>`.
  mutating func parseArrowFunction(
    from start: Int, parameterMark: Int, isAsync: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    guard !token.isPrecededByLineTerminator else { throw unexpectedToken() }
    let isSimple = scratch[parameterMark...].allSatisfy { identifierName(of: $0) != nil }
    var arrowContext = context.intersection(.inheritedByArrowFunctions).union(.return)
    if isAsync { arrowContext.insert(.await) }
    let disallowsIn = context.contains(.disallowIn)
    let state = enterFunction(context: arrowContext)
    try advance()
    var flags: JSFunctionFlags = isAsync ? .async : []
    let body: JSNodeID
    if isPunctuator(.leftBrace) {
      body = try parseFunctionBody(
        name: nil, parameterMark: parameterMark, isSimple: isSimple, allowsDuplicates: false)
    } else {
      flags.insert(.expressionBody)
      pushScope(.function)
      try declareParameters(
        parameterMark..<scratch.count, becameStrict: false, allowsDuplicates: false)
      if disallowsIn { context.insert(.disallowIn) }
      body = try parseAssignment()
      popScope()
    }
    if isSimple { flags.insert(.simpleParameters) }
    if isStrict { flags.insert(.strict) }
    let parameters = finishList(from: parameterMark)
    leaveFunction(state)
    let function = JSFunction(name: nil, parameters: parameters, body: body, flags: flags)
    return makeNode(.arrowFunctionExpression(function), from: start)
  }
}
