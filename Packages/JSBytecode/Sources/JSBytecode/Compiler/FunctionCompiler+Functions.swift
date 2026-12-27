import JSParser

/// Functions: making a closure here, and compiling a function's own code
/// (FunctionDeclarationInstantiation and the body).
extension FunctionCompiler {
  /// Compiles the function into a code block of its own and emits the
  /// closure that makes it, closing over the innermost environment here.
  mutating func compileFunction(
    _ node: JSNodeID,
    _ function: JSFunction,
    name explicitName: [UInt16]?,
    kind requestedKind: FunctionKind = .normal,
    into destination: Register
  ) throws(JSCompileError) {
    let parent = currentEnvironment()
    let index = try compileFunctionCode(node, function, name: explicitName, kind: requestedKind)
    emit(.createClosure(destination, index, parent))
  }

  /// Compiles a function into a code block of its own, nested in this one,
  /// and returns its index.
  mutating func compileFunctionCode(
    _ node: JSNodeID,
    _ function: JSFunction,
    name explicitName: [UInt16]?,
    kind requestedKind: FunctionKind,
    isDerived: Bool = false
  ) throws(JSCompileError) -> FunctionIndex {
    let isAsync = function.flags.contains(.async)
    guard let functionScope = analysis.scopes(openedBy: node).last else {
      throw error("A function without a scope", at: node)
    }
    var kind = requestedKind
    if case .arrowFunctionExpression = tree[node].kind { kind = .arrow }
    if function.flags.contains(.generator) { kind = .generator }
    var compiler = FunctionCompiler(
      unit: unit, kind: kind, functionScope: functionScope, outerScopes: environmentChain(),
      isStrict: function.flags.contains(.strict) || kind == .classConstructor)
    compiler.code.name =
      function.name.map { Array(tree[$0].nameText(in: tree).utf16) } ?? explicitName ?? []
    compiler.code.sourceText = unit.sourceText(of: node)
    if isDerived { compiler.code.flags.insert(.derived) }
    if isAsync { compiler.code.flags.insert(.async) }
    compiler.isDerivedConstructor = isDerived || (kind == .arrow && isDerivedConstructor)
    if kind == .arrow, isDerivedConstructor, analysis[functionScope].flags.contains(.usesThis) {
      compiler.code.flags.insert(.sharesThis)
    }
    compiler.directEvalAllowances =
      kind == .arrow
      ? directEvalAllowances
      : Self.directEvalAllowances(of: requestedKind, isDerived: isDerived)
    try compiler.compileOwnCode(node, function)
    code.functions.append(compiler.code)
    return FunctionIndex(UInt32(code.functions.count - 1))
  }

  /// The scopes a function's node opens for the function itself: not the
  /// block around a function declaration that is an `if` clause (Annex
  /// B.3.3), which belongs to the code the function is declared in.
  func ownScopes(openedBy node: JSNodeID) -> [JSScopeID] {
    analysis.scopes(openedBy: node).filter { analysis[$0].kind != .block }
  }

  /// The function's own code: its prologue, then its body.
  mutating func compileOwnCode(_ node: JSNodeID, _ function: JSFunction)
    throws(JSCompileError)
  {
    let parameters = Array(tree[function.parameters])
    let hasRest = parameters.last.map { Self.isRest(tree[$0].kind) } ?? false
    let positional = hasRest ? parameters.dropLast() : parameters[...]
    code.parameterCount = positional.count
    code.length = positional.prefix { !Self.hasDefault(tree[$0].kind) }.count
    let isOrdinary = code.kind == .normal && !code.flags.contains(.async)
    if isOrdinary || code.kind == .classConstructor { code.flags.insert(.constructor) }
    if analysis[functionScope].flags.contains(.usesThis) { code.flags.insert(.usesThis) }
    nextRegister = UInt16(2 + positional.count)
    code.registerCount = max(code.registerCount, Int(nextRegister))
    closureEnvironment = allocate()
    if code.flags.contains(.derived), innerCodeUsesThis() { code.thisCellRegister = allocate() }
    emit(.nop)
    let asyncStart = startAsyncFunction()
    if code.kind == .classConstructor, !code.flags.contains(.derived) { emit(.initializeFields) }
    let isSimple = function.flags.contains(.simpleParameters)
    if isSimple { placeSimpleParameters(positional) }
    _ = enterScopes(ownScopes(openedBy: node))
    try initializeFunctionScope(isSimple: isSimple)
    if isSimple { mapArguments(positional) }
    isCompilingParameters = !isSimple
    // The rest array is in its register from the start of the call, so the
    // register is taken before the other parameters' defaults use any.
    let rest = hasRest ? allocate() : nil
    code.restRegister = rest
    if !isSimple { try bindParameters(Array(positional)) }
    if let rest, case .restElement(let target) = tree[parameters[parameters.count - 1]].kind {
      try bindPattern(target, from: rest, mode: .initialize)
    }
    isCompilingParameters = false
    let bodyStart = try compileBody(function)
    finishAsyncFunction(from: asyncStart ?? bodyStart)
    finishClosureEnvironment()
  }

  static func isRest(_ kind: JSNodeKind) -> Bool {
    if case .restElement = kind { return true }
    return false
  }

  static func hasDefault(_ kind: JSNodeKind) -> Bool {
    switch kind {
    case .assignmentPattern, .restElement: true
    default: false
    }
  }

  /// Simple parameters live in their argument registers. A name given twice
  /// is the later parameter (sloppy mode only allows it).
  private mutating func placeSimpleParameters(_ parameters: ArraySlice<JSNodeID>) {
    for (offset, parameter) in parameters.enumerated() {
      guard let binding = analysis.binding(declaredBy: parameter),
        unit.placement(of: binding) == .register
      else { continue }
      bindingRegisters[binding] = Register.firstArgument.advanced(by: offset)
    }
  }

  /// The parts of FunctionDeclarationInstantiation that do not depend on
  /// the body: the function's own name, simple parameters kept in an
  /// environment, the arguments object, and `var` bindings in an
  /// environment, which start undefined rather than empty. The arguments
  /// object comes first: the interpreter fills its register when the frame
  /// is pushed, so no temporary may use that register before it is read.
  private mutating func initializeFunctionScope(isSimple: Bool) throws(JSCompileError) {
    let scopes =
      [functionScope] + ownScopes(openedBy: analysis[functionScope].node).dropLast()
    let bindings = scopes.flatMap { analysis[$0].bindings }
    let arguments = bindings.filter { analysis[$0].kind == .arguments }
    let others = bindings.filter { analysis[$0].kind != .arguments }
    for binding in arguments + others {
      try initializeAtEntry(binding, isSimple: isSimple)
    }
  }

  private mutating func initializeAtEntry(_ binding: JSBindingID, isSimple: Bool)
    throws(JSCompileError)
  {
    let node = analysis[functionScope].node
    switch analysis[binding].kind {
    case .functionName:
      if case .slot = unit.placement(of: binding) {
        try writeBinding(binding, from: .callee, mode: .initialize, at: node)
      }
    case .parameter where isSimple:
      guard case .slot = unit.placement(of: binding), let declaration = analysis[binding].node,
        let position = parameterPosition(of: declaration)
      else { return }
      try writeBinding(
        binding, from: Register.firstArgument.advanced(by: position), mode: .initialize, at: node)
    case .arguments:
      let arguments = allocate()
      code.argumentsRegister = arguments
      try writeBinding(binding, from: arguments, mode: .initialize, at: node)
    case .var:
      try initializeToUndefined(binding, at: node)
    default: break
    }
  }

  /// Maps each index of a mapped arguments object to the slot of its
  /// parameter, once the parameters are in their slots. Of two parameters
  /// with one name, only the later is mapped.
  ///
  /// ECMA-262 section 10.4.4.7: <https://tc39.es/ecma262/#sec-createmappedargumentsobject>
  private mutating func mapArguments(_ parameters: ArraySlice<JSNodeID>) {
    guard let arguments = code.argumentsRegister, unit.mapsParameters(analysis[functionScope])
    else { return }
    code.flags.insert(.mappedArguments)
    for (offset, parameter) in parameters.enumerated() {
      guard let binding = analysis.binding(declaredBy: parameter),
        parameterPosition(of: parameter) == offset,
        case .slot(let slot) = unit.placement(of: binding),
        let access = slotAccess(binding, slot: slot)
      else { continue }
      emit(.mapArgument(arguments, UInt16(offset), access.environment, slot))
    }
  }

  /// A `var` in an environment starts undefined; one in a register already
  /// is, since the interpreter starts every register past the arguments so.
  mutating func initializeToUndefined(_ binding: JSBindingID, at node: JSNodeID)
    throws(JSCompileError)
  {
    guard case .slot = unit.placement(of: binding) else { return }
    let mark = nextRegister
    let undefined = allocate()
    emit(.loadUndefined(undefined))
    try writeBinding(binding, from: undefined, mode: .initialize, at: node)
    release(to: mark)
  }

  /// The position of the last simple parameter declared by an identifier
  /// with the same name.
  private func parameterPosition(of declaration: JSNodeID) -> Int? {
    let function = analysis[functionScope].node
    let parameters: JSNodeList
    switch tree[function].kind {
    case .functionDeclaration(let parts), .functionExpression(let parts),
      .arrowFunctionExpression(let parts):
      parameters = parts.parameters
    default: return nil
    }
    let binding = analysis.binding(declaredBy: declaration)
    return tree[parameters].lastIndex { analysis.binding(declaredBy: $0) == binding }
      .map { $0 - tree[parameters].startIndex }
  }

  /// Binds parameters with defaults or patterns in order
  /// (IteratorBindingInitialization of the formal parameters).
  private mutating func bindParameters(_ parameters: [JSNodeID]) throws(JSCompileError) {
    for (offset, parameter) in parameters.enumerated() {
      try bindPattern(
        parameter, from: Register.firstArgument.advanced(by: offset), mode: .initialize)
    }
  }

  /// Compiles the body, and returns where an async generator's body starts
  /// running (after `generatorStart`), or nil for any other function.
  private mutating func compileBody(_ function: JSFunction) throws(JSCompileError) -> Label? {
    if function.flags.contains(.expressionBody), returnsInTailPosition {
      try compileTailReturn(function.body)
      return nil
    }
    let result = allocate()
    if function.flags.contains(.expressionBody) {
      try compileExpression(function.body, into: result)
      emitFunctionReturn(result)
      return nil
    }
    guard case .blockStatement(let statements) = tree[function.body].kind else {
      throw error("A function body that is not a block", at: function.body)
    }
    // Allocated outside the body's scopes, so the register stays the
    // generator's through the code after them.
    let generator = code.kind == .generator ? allocate() : nil
    let mark = enterScopes(openedBy: function.body)
    try initializeBodyVariables(function.body)
    try hoistFunctions(in: tree[statements])
    var bodyStart: Label?
    if let generator {
      // Declaration instantiation is done; the body runs on the first
      // `next()` (EvaluateGeneratorBody and EvaluateAsyncGeneratorBody).
      generatorRegister = generator
      emit(.generatorStart(generator))
      if code.flags.contains(.async) {
        asyncRegister = generator
        bodyStart = here
      }
    }
    try compileStatementList(Array(tree[statements]))
    leaveScopes(mark)
    emit(.loadUndefined(result))
    emitFunctionReturn(result)
    return bodyStart
  }

  /// With parameter expressions, the body's `var`s are a scope of their
  /// own, and one named like a parameter starts with its value (step 28.f.i
  /// of FunctionDeclarationInstantiation).
  private mutating func initializeBodyVariables(_ body: JSNodeID) throws(JSCompileError) {
    for scope in analysis.scopes(openedBy: body) where analysis[scope].kind == .functionBody {
      for binding in analysis[scope].bindings where analysis[binding].kind == .var {
        let name = analysis[binding].name
        let parameter = analysis[functionScope].bindings.first { analysis[$0].name == name }
        guard let parameter else {
          try initializeToUndefined(binding, at: body)
          continue
        }
        let mark = nextRegister
        let value = allocate()
        try readBinding(parameter, into: value, checked: false, at: body)
        try writeBinding(binding, from: value, mode: .initialize, at: body)
        release(to: mark)
      }
    }
  }

  /// Puts the callee's [[Environment]] in its register at the start of the
  /// code, if anything used it.
  mutating func finishClosureEnvironment() {
    if usesClosureEnvironment { code.instructions[0] = .loadClosureEnvironment(closureEnvironment) }
  }
}

extension JSNode {
  /// The name of an `identifier` node.
  func nameText(in tree: JSSyntaxTree) -> String {
    if case .identifier(let nameID) = kind { return tree.name(nameID) }
    return ""
  }
}
