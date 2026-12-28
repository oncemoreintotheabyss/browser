import JSParser

/// Statements and declarations.
extension FunctionCompiler {
  mutating func compileStatement(_ node: JSNodeID) throws(JSCompileError) {
    noteLocation(of: node)
    if case .labeledStatement = tree[node].kind {} else if !isLoop(node) { pendingLabels = [] }
    if let completion, startsWithUndefinedCompletion(node) { emit(.loadUndefined(completion)) }
    switch tree[node].kind {
    case .expressionStatement(let expression, _): try compileExpressionStatement(expression)
    case .variableDeclaration(let kind, let declarations):
      try compileVariableDeclaration(kind, declarations)
    case .functionDeclaration: try compileFunctionDeclarationStatement(node)
    case .returnStatement(let argument): try compileReturn(argument)
    case .ifStatement(let test, let consequent, let alternate):
      try compileIf(test, consequent, alternate)
    case .blockStatement(let body): try compileBlock(node, body)
    case .emptyStatement, .debuggerStatement: break
    case .throwStatement(let argument):
      let mark = nextRegister
      let value = try compileOperand(argument)
      noteLocation(of: node)
      emit(.throw(value))
      release(to: mark)
    case .whileStatement(let test, let body): try compileWhile(test, body)
    case .doWhileStatement(let body, let test): try compileDoWhile(body, test)
    case .forStatement(let initializer, let test, let update, let body):
      try compileFor(node, initializer, test, update, body)
    case .forInStatement(let left, let right, let body):
      try compileForIn(node, left, right, body)
    case .forOfStatement(let left, let right, let body, let isAwait):
      if isAwait {
        try compileForAwait(node, left, right, body)
      } else {
        try compileForOf(node, left, right, body)
      }
    case .labeledStatement(let label, let body): try compileLabeled(label, body)
    case .breakStatement(let label): try compileBreak(label, at: node)
    case .continueStatement(let label): try compileContinue(label, at: node)
    case .switchStatement(let discriminant, let cases):
      try compileSwitch(node, discriminant, cases)
    case .tryStatement(let block, let handler, let finalizer):
      try compileTry(block, handler, finalizer)
    case .classDeclaration(let parts): try compileClassDeclaration(node, parts)
    case .withStatement(let object, let body): try compileWith(node, object, body)
    case .importDeclaration, .exportNamedDeclaration, .exportAllDeclaration, .exportDeclaration,
      .exportDefaultDeclaration:
      try compileModuleItem(node)
    default: throw error("\(Self.kindName(tree[node].kind)) is not supported yet", at: node)
    }
  }

  /// Whether the statement's completion value is undefined when its parts
  /// leave it empty: `if` and `switch` (UpdateEmpty with undefined), loops
  /// (V starts undefined), and `try`. The completion register is reset as
  /// the statement starts, and the statements inside overwrite it.
  func startsWithUndefinedCompletion(_ node: JSNodeID) -> Bool {
    switch tree[node].kind {
    case .ifStatement, .switchStatement, .tryStatement: true
    default: isLoop(node)
    }
  }

  func isLoop(_ node: JSNodeID) -> Bool {
    switch tree[node].kind {
    case .whileStatement, .doWhileStatement, .forStatement, .forInStatement, .forOfStatement: true
    default: false
    }
  }

  private mutating func compileExpressionStatement(_ expression: JSNodeID) throws(JSCompileError) {
    if let completion {
      try compileExpression(expression, into: completion)
    } else {
      try compileDiscarded(expression)
    }
  }

  mutating func compileVariableDeclaration(_ kind: JSVariableKind, _ declarations: JSNodeList)
    throws(JSCompileError)
  {
    if kind == .using || kind == .awaitUsing {
      try compileUsingDeclaration(kind, declarations)
      return
    }
    for declarator in tree[declarations] {
      guard case .variableDeclarator(let target, let initializer) = tree[declarator].kind else {
        continue
      }
      if initializer == nil, kind == .var { continue }
      if kind == .var, let initializer, let scopes = try withScopes(of: target) {
        try compileVarInWith(target, initializer, through: scopes)
        continue
      }
      let mark = nextRegister
      let value = allocate()
      if let initializer {
        try compileValue(initializer, named: namingName(of: target), into: value)
      } else {
        emit(.loadUndefined(value))
      }
      try bindPattern(target, from: value, mode: kind == .var ? .assign : .initialize)
      release(to: mark)
    }
  }

  /// `var x = initializer` inside a `with`: the binding is resolved, through
  /// the `with` objects, before the initializer runs, and written there even
  /// if the initializer removed it (VariableDeclaration's evaluation).
  private mutating func compileVarInWith(
    _ target: JSNodeID, _ initializer: JSNodeID, through scopes: [WithScope]
  ) throws(JSCompileError) {
    let mark = nextRegister
    let object = try resolveWithObject(target, through: scopes)
    let value = allocate()
    try compileValue(initializer, named: namingName(of: target), into: value)
    try writeDynamic(target, object: object, from: value, mode: .assign)
    release(to: mark)
  }

  /// The function was made when its scope was entered. In sloppy mode a
  /// function declared in a block is also assigned to the `var` of the
  /// same name when its declaration is evaluated (Annex B.3.2.1). The
  /// variable environment's binding is set itself, as a declaration's is,
  /// not looked up through a `with` around a direct eval (B.3.2.3).
  private mutating func compileFunctionDeclarationStatement(_ node: JSNodeID)
    throws(JSCompileError)
  {
    guard case .functionDeclaration(let function) = tree[node].kind, let nameNode = function.name,
      let binding = analysis.binding(declaredBy: nameNode),
      let variable = analysis[binding].annexBVariable
    else { return }
    let mark = nextRegister
    let value = allocate()
    try readBinding(binding, into: value, checked: false, at: nameNode)
    try writeBinding(variable, from: value, mode: .initialize, at: nameNode)
    release(to: mark)
  }

  private mutating func compileReturn(_ argument: JSNodeID?) throws(JSCompileError) {
    let mark = nextRegister
    if let argument, returnsInTailPosition {
      try compileTailReturn(argument)
    } else if let argument {
      emitReturn(returnedValue(try compileOperand(argument)))
    } else {
      let value = allocate()
      emit(.loadUndefined(value))
      emitReturn(value)
    }
    release(to: mark)
  }

  private mutating func compileIf(_ test: JSNodeID, _ consequent: JSNodeID, _ alternate: JSNodeID?)
    throws(JSCompileError)
  {
    let mark = nextRegister
    let condition = try compileOperand(test)
    let toAlternate = emitJump { .jumpIfFalse(condition, $0) }
    release(to: mark)
    try compileScopedStatement(consequent)
    guard let alternate else {
      bind(toAlternate, to: here)
      return
    }
    let toEnd = emitJump { .jump($0) }
    bind(toAlternate, to: here)
    try compileScopedStatement(alternate)
    bind(toEnd, to: here)
  }

  /// A statement that may open a scope of its own: a function declaration
  /// that is the whole body of an `if` (Annex B.3.3).
  mutating func compileScopedStatement(_ node: JSNodeID) throws(JSCompileError) {
    let mark = enterScopes(openedBy: node)
    if !mark.bindings.isEmpty || !analysis.scopes(openedBy: node).isEmpty,
      case .functionDeclaration = tree[node].kind
    {
      try hoistFunctions(in: [node])
    }
    try compileStatement(node)
    leaveScopes(mark)
  }

  /// A class declaration binds its name in the enclosing scope once the
  /// class is made (BindingClassDeclarationEvaluation).
  private mutating func compileClassDeclaration(_ node: JSNodeID, _ parts: JSClass)
    throws(JSCompileError)
  {
    let mark = nextRegister
    let value = allocate()
    try compileClass(node, parts, name: nil, into: value)
    if let nameNode = parts.name, let binding = analysis.binding(declaredBy: nameNode) {
      try writeBinding(binding, from: value, mode: .initialize, at: nameNode)
    }
    release(to: mark)
  }

  mutating func compileBlock(_ node: JSNodeID, _ body: JSNodeList) throws(JSCompileError) {
    let mark = enterScopes(openedBy: node)
    try hoistFunctions(in: tree[body])
    try compileStatementList(Array(tree[body]))
    leaveScopes(mark)
  }
}
