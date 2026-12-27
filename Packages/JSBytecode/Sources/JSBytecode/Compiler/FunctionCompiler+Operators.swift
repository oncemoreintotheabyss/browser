import JSParser

/// Binary, logical, unary, and update operators.
extension FunctionCompiler {
  mutating func compileBinary(
    _ operation: JSBinaryOperator,
    _ left: JSNodeID,
    _ right: JSNodeID,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    if Self.isPrivateName(tree[left].kind) {
      try compilePrivateIn(left, right, into: destination, at: node)
      return
    }
    let mark = nextRegister
    let leftValue = try compileOperand(left, before: tree[right].range)
    let rightValue = try compileOperand(right)
    noteLocation(of: node)
    emit(Self.instruction(for: operation, destination, leftValue, rightValue))
    release(to: mark)
  }

  static func instruction(
    for operation: JSBinaryOperator,
    _ destination: Register,
    _ left: Register,
    _ right: Register
  ) -> Instruction {
    switch operation {
    case .add: .add(destination, left, right)
    case .bitwiseAnd: .bitwiseAnd(destination, left, right)
    case .bitwiseOr: .bitwiseOr(destination, left, right)
    case .bitwiseXor: .bitwiseXor(destination, left, right)
    case .divide: .divide(destination, left, right)
    case .equal: .equal(destination, left, right)
    case .exponentiate: .exponentiate(destination, left, right)
    case .greaterThan: .greaterThan(destination, left, right)
    case .greaterThanOrEqual: .greaterThanOrEqual(destination, left, right)
    case .instanceOf: .instanceOf(destination, left, right)
    case .isIn: .hasProperty(destination, left, right)
    case .leftShift: .leftShift(destination, left, right)
    case .lessThan: .lessThan(destination, left, right)
    case .lessThanOrEqual: .lessThanOrEqual(destination, left, right)
    case .multiply: .multiply(destination, left, right)
    case .notEqual: .notEqual(destination, left, right)
    case .remainder: .remainder(destination, left, right)
    case .signedRightShift: .signedRightShift(destination, left, right)
    case .strictEqual: .strictEqual(destination, left, right)
    case .strictNotEqual: .strictNotEqual(destination, left, right)
    case .subtract: .subtract(destination, left, right)
    case .unsignedRightShift: .unsignedRightShift(destination, left, right)
    }
  }

  /// The binary operator a compound assignment applies, or nil for `=` and
  /// the logical assignments.
  static func binaryOperator(of operation: JSAssignmentOperator) -> JSBinaryOperator? {
    switch operation {
    case .add: .add
    case .assign, .logicalAnd, .logicalOr, .nullishCoalescing: nil
    case .bitwiseAnd: .bitwiseAnd
    case .bitwiseOr: .bitwiseOr
    case .bitwiseXor: .bitwiseXor
    case .divide: .divide
    case .exponentiate: .exponentiate
    case .leftShift: .leftShift
    case .multiply: .multiply
    case .remainder: .remainder
    case .signedRightShift: .signedRightShift
    case .subtract: .subtract
    case .unsignedRightShift: .unsignedRightShift
    }
  }

  /// `&&`, `||`, and `??`: the right side runs only if the left side's value
  /// asks for it, and the result is whichever side ran last.
  mutating func compileLogical(
    _ operation: JSLogicalOperator,
    _ left: JSNodeID,
    _ right: JSNodeID,
    into destination: Register
  ) throws(JSCompileError) {
    try compileExpression(left, into: destination)
    let toEnd = emitShortCircuit(operation, destination)
    try compileExpression(right, into: destination)
    bind(toEnd, to: here)
  }

  /// The jump that skips the right side of a logical operator.
  mutating func emitShortCircuit(_ operation: JSLogicalOperator, _ value: Register) -> Int {
    switch operation {
    case .logicalAnd: emitJump { .jumpIfFalse(value, $0) }
    case .logicalOr: emitJump { .jumpIfTrue(value, $0) }
    case .nullishCoalescing: emitJump { .jumpIfNotNullish(value, $0) }
    }
  }

  mutating func compileUnary(
    _ operation: JSUnaryOperator,
    _ argument: JSNodeID,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    if operation == .delete {
      try compileDelete(argument, into: destination)
      return
    }
    if operation == .typeof, let global = try unresolvedGlobalName(argument) {
      emit(.getGlobalOrUndefined(destination, global))
      emit(.typeOf(destination, destination))
      return
    }
    if operation == .typeof, case let inner = unparenthesized(argument),
      case .identifier = tree[inner].kind, try withScopes(of: inner) != nil
    {
      try compileIdentifier(inner, into: destination, orUndefined: true)
      emit(.typeOf(destination, destination))
      return
    }
    let mark = nextRegister
    let value = try compileOperand(argument)
    noteLocation(of: node)
    switch operation {
    case .bitwiseNot: emit(.bitwiseNot(destination, value))
    case .logicalNot: emit(.logicalNot(destination, value))
    case .minus: emit(.negate(destination, value))
    case .plus: emit(.toNumber(destination, value))
    case .typeof: emit(.typeOf(destination, value))
    case .void: emit(.loadUndefined(destination))
    case .delete: break
    }
    release(to: mark)
  }

  /// The name of an identifier (parentheses aside) that no scope declares
  /// and no `with` can intercept.
  mutating func unresolvedGlobalName(_ node: JSNodeID) throws(JSCompileError) -> NameIndex? {
    let inner = unparenthesized(node)
    guard case .identifier = tree[inner].kind, let reference = analysis.reference(at: inner),
      reference.binding == nil, try withScopes(of: inner) == nil,
      outerBinding(ofIdentifier: inner) == nil
    else { return nil }
    return name(ofIdentifier: inner)
  }

  /// The expression inside any parentheses.
  func unparenthesized(_ node: JSNodeID) -> JSNodeID {
    var inner = node
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    return inner
  }

  /// The `delete` operator (13.5.1.2).
  mutating func compileDelete(_ argument: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    var inner = argument
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    switch tree[inner].kind {
    case .chainExpression(let expression):
      try compileChainDelete(expression, into: destination)
    case .memberExpression(let object, let property, let isComputed, let isOptional):
      if case .superExpression = tree[object].kind {
        try compileSuperDelete(property, isComputed: isComputed)
        return
      }
      let mark = nextRegister
      let base = try compileOperand(object)
      if isOptional {
        chainExits[chainExits.count - 1].append(emitJump { .jumpIfNullish(base, $0) })
      }
      if isComputed {
        let key = try compileOperand(property)
        emit(.deleteIndexed(destination, base, key))
      } else {
        emit(.deleteProperty(destination, base, name(ofIdentifier: property)))
      }
      release(to: mark)
    case .identifier:
      if let scopes = try withScopes(of: inner) {
        try compileDynamicDelete(inner, through: scopes, into: destination)
      } else {
        compileStaticDelete(inner, into: destination)
      }
    default:
      try compileDiscarded(argument)
      emit(.loadBoolean(destination, true))
    }
  }

  /// `delete` of an optional chain: the chain's last reference is deleted,
  /// and a short-circuit anywhere in the chain makes the result true
  /// (OptionalChain's evaluation gives undefined, which is not a reference).
  private mutating func compileChainDelete(_ expression: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    chainExits.append([])
    try compileDelete(expression, into: destination)
    let exits = chainExits.removeLast()
    guard !exits.isEmpty else { return }
    let toEnd = emitJump { .jump($0) }
    bind(exits, to: here)
    emit(.loadBoolean(destination, true))
    bind(toEnd, to: here)
  }
}
