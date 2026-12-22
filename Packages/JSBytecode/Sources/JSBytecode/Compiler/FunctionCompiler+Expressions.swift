import JSParser

/// Expressions: each is compiled to leave its value in a destination
/// register. A destination may be written before the expression is done, so
/// callers pass a register nothing else reads.
extension FunctionCompiler {
  mutating func compileExpression(_ node: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    switch tree[node].kind {
    case .numberLiteral(let value): loadNumber(value, into: destination)
    case .bigIntLiteral(let digits): loadBigInt(digits, at: node, into: destination)
    case .stringLiteral(let value): loadString(tree.string(value), into: destination)
    case .booleanLiteral(let value): emit(.loadBoolean(destination, value))
    case .nullLiteral: emit(.loadNull(destination))
    case .identifier: try compileIdentifier(node, into: destination)
    case .thisExpression: compileThis(into: destination)
    case .classExpression(let parts): try compileClass(node, parts, name: nil, into: destination)
    case .parenthesizedExpression(let inner): try compileExpression(inner, into: destination)
    case .sequenceExpression(let expressions):
      for expression in tree[expressions] { try compileExpression(expression, into: destination) }
    case .binaryExpression(let operation, let left, let right):
      try compileBinary(operation, left, right, into: destination, at: node)
    case .logicalExpression(let operation, let left, let right):
      try compileLogical(operation, left, right, into: destination)
    case .unaryExpression(let operation, let argument):
      try compileUnary(operation, argument, into: destination, at: node)
    case .updateExpression(let operation, let argument, let isPrefix):
      try compileUpdate(operation, argument, isPrefix: isPrefix, into: destination)
    case .assignmentExpression(let operation, let left, let right):
      try compileAssignment(operation, left, right, into: destination)
    case .conditionalExpression(let test, let consequent, let alternate):
      try compileConditional(test, consequent, alternate, into: destination)
    case .memberExpression: try compileMember(node, into: destination)
    case .callExpression: try compileCall(node, into: destination)
    case .newExpression(let callee, let arguments):
      try compileNew(callee, arguments, into: destination, at: node)
    case .chainExpression(let expression): try compileChain(expression, into: destination)
    case .objectExpression(let properties): try compileObject(properties, into: destination)
    case .arrayExpression(let elements): try compileArray(elements, into: destination)
    case .templateLiteral(let quasis, let expressions):
      try compileTemplate(quasis, expressions, into: destination)
    case .taggedTemplateExpression(let tag, let quasi):
      try compileTaggedTemplate(tag, quasi, into: destination, at: node)
    case .functionExpression(let function), .arrowFunctionExpression(let function):
      try compileFunction(node, function, name: nil, into: destination)
    case .regularExpressionLiteral(let pattern, let flags):
      emit(
        .newRegularExpression(
          destination, constant(.string(Array(tree.name(pattern).utf16))),
          constant(.string(Array(tree.name(flags).utf16)))))
    case .metaProperty, .importExpression: try compileMetaOrImport(node, into: destination)
    case .yieldExpression(let argument, let isDelegate):
      try compileYield(argument, isDelegate: isDelegate, into: destination, at: node)
    case .awaitExpression(let argument):
      try compileAwait(argument, into: destination, at: node)
    default: throw error("\(Self.kindName(tree[node].kind)) is not supported yet", at: node)
    }
  }

  /// Compiles an expression and returns the register its value is in: the
  /// binding's own register for a variable kept in one, when nothing in
  /// `later` (evaluated before the value is used) can assign to it.
  mutating func compileOperand(_ node: JSNodeID, before later: JSSourceRange? = nil)
    throws(JSCompileError) -> Register
  {
    if let register = bindingRegister(ofIdentifier: node),
      later.map({ !unit.containsAssignment($0) }) ?? true
    {
      return register
    }
    let register = allocate()
    try compileExpression(node, into: register)
    return register
  }

  /// Compiles an expression for its effects only. An update or assignment
  /// of a variable kept in a register then writes the register directly.
  mutating func compileDiscarded(_ node: JSNodeID) throws(JSCompileError) {
    switch tree[node].kind {
    case .parenthesizedExpression(let inner):
      try compileDiscarded(inner)
      return
    case .updateExpression(let operation, let argument, _):
      if let register = writableBindingRegister(argument) {
        emit(
          operation == .increment ? .increment(register, register) : .decrement(register, register))
        return
      }
    case .assignmentExpression(let operation, let left, let right):
      if let register = writableBindingRegister(left), !operation.isLogical {
        try compileAssignment(operation, into: register, right, naming: namingName(of: left))
        return
      }
    default: break
    }
    let mark = nextRegister
    try compileExpression(node, into: allocate())
    release(to: mark)
  }

  /// `register = right` or `register op= right` for a variable in a
  /// register, writing it directly when the value's last instruction is the
  /// only one that writes its destination.
  private mutating func compileAssignment(
    _ operation: JSAssignmentOperator,
    into register: Register,
    _ right: JSNodeID,
    naming: [UInt16]?
  ) throws(JSCompileError) {
    let mark = nextRegister
    if let binary = Self.binaryOperator(of: operation) {
      let value = try compileOperand(right)
      emit(Self.instruction(for: binary, register, register, value))
    } else if writesDestinationLast(right) {
      try compileValue(right, named: naming, into: register)
    } else {
      let value = allocate()
      try compileValue(right, named: naming, into: value)
      emit(.move(register, value))
    }
    release(to: mark)
  }

  /// Whether compiling the expression writes its destination only with its
  /// last instruction, after reading everything else.
  func writesDestinationLast(_ node: JSNodeID) -> Bool {
    switch tree[node].kind {
    case .binaryExpression, .booleanLiteral, .callExpression, .functionExpression,
      .arrowFunctionExpression, .memberExpression, .newExpression, .nullLiteral,
      .numberLiteral, .stringLiteral, .thisExpression:
      true
    case .unaryExpression(let operation, _): operation != .delete && operation != .typeof
    default: false
    }
  }

  /// The register of a variable that an assignment may write directly: kept
  /// in a register, mutable, and needing no temporal dead zone check.
  func writableBindingRegister(_ node: JSNodeID) -> Register? {
    guard let register = bindingRegister(ofIdentifier: node),
      let binding = analysis.reference(at: node)?.binding
    else { return nil }
    switch analysis[binding].kind {
    case .const, .functionName, .className, .using, .awaitUsing: return nil
    default: return register
    }
  }

  /// Compiles an expression, naming it `name` if it is an anonymous function
  /// definition (NamedEvaluation).
  mutating func compileNamed(_ node: JSNodeID, name: [UInt16], into destination: Register)
    throws(JSCompileError)
  {
    var inner = node
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    switch tree[inner].kind {
    case .functionExpression(let function) where function.name == nil:
      try compileFunction(inner, function, name: name, into: destination)
    case .arrowFunctionExpression(let function):
      try compileFunction(inner, function, name: name, into: destination)
    case .classExpression(let parts) where parts.name == nil:
      try compileClass(inner, parts, name: name, into: destination)
    default: try compileExpression(node, into: destination)
    }
  }

  /// Whether the expression is an anonymous function definition
  /// (IsAnonymousFunctionDefinition), parentheses aside.
  func isAnonymousFunction(_ node: JSNodeID) -> Bool {
    var inner = node
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    switch tree[inner].kind {
    case .functionExpression(let function): return function.name == nil
    case .classExpression(let parts): return parts.name == nil
    case .arrowFunctionExpression: return true
    default: return false
    }
  }

  static func kindName(_ kind: JSNodeKind) -> String {
    let description = String(describing: kind)
    return String(description.prefix { $0 != "(" })
  }

  mutating func compileConditional(
    _ test: JSNodeID,
    _ consequent: JSNodeID,
    _ alternate: JSNodeID,
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let condition = try compileOperand(test)
    let toAlternate = emitJump { .jumpIfFalse(condition, $0) }
    release(to: mark)
    try compileExpression(consequent, into: destination)
    let toEnd = emitJump { .jump($0) }
    bind(toAlternate, to: here)
    try compileExpression(alternate, into: destination)
    bind(toEnd, to: here)
  }
}
