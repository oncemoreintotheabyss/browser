import JSParser

/// A reference an assignment or update writes, with its base and key
/// already evaluated.
enum AssignmentTarget {
  case identifier(JSNodeID)
  /// An identifier a `with` may intercept, resolved once: the register
  /// holds the `with` object that has the binding, or undefined.
  case withIdentifier(JSNodeID, object: Register)
  case property(object: Register, name: NameIndex)
  case indexed(object: Register, key: Register)
  /// `super[key]`, with the base GetSuperBase found.
  case superProperty(base: Register, key: Register)
  /// `object.#name`, with the Private Name in a register.
  case privateMember(object: Register, name: Register)
  /// A call in sloppy mode, which has already been made and thrown its
  /// ReferenceError: nothing after it runs, so reading and writing it
  /// emit nothing.
  case call
  /// A name no binding declares, written in strict mode code: the register
  /// holds whether the global environment had it when it was resolved,
  /// before the value was evaluated.
  case strictGlobal(JSNodeID, resolved: Register)
}

/// Assignments and updates (13.15.2, 13.4).
extension FunctionCompiler {
  /// Evaluates the parts of a simple assignment target that come before
  /// the value: the base object and the key.
  mutating func evaluateTarget(_ node: JSNodeID) throws(JSCompileError) -> AssignmentTarget {
    switch tree[node].kind {
    case .identifier:
      guard let scopes = try withScopes(of: node) else { return .identifier(node) }
      return .withIdentifier(node, object: try resolveWithObject(node, through: scopes))
    case .parenthesizedExpression(let inner): return try evaluateTarget(inner)
    case .memberExpression(let object, let property, let isComputed, _):
      if Self.isSuper(tree[object].kind) {
        let (base, key) = try evaluateSuperReference(property, isComputed: isComputed)
        return .superProperty(base: base, key: key)
      }
      let base = allocate()
      try compileExpression(object, into: base)
      if Self.isPrivateName(tree[property].kind) {
        let privateName = allocate()
        try compilePrivateName(property, into: privateName)
        return .privateMember(object: base, name: privateName)
      }
      if !isComputed { return .property(object: base, name: name(ofIdentifier: property)) }
      let key = allocate()
      try compileExpression(property, into: key)
      return .indexed(object: base, key: key)
    case .callExpression:
      try compileCallTarget(node)
      return .call
    default: throw error("Invalid assignment target", at: node)
    }
  }

  /// The target of an assignment that writes without reading first. In
  /// strict mode code, a name no binding declares is resolved before the
  /// value is evaluated: PutValue throws a ReferenceError if it was
  /// unresolvable then, even if the value's evaluation has since made it.
  ///
  /// ECMA-262 section 6.2.5.6: <https://tc39.es/ecma262/#sec-putvalue>
  mutating func evaluateWrittenTarget(_ node: JSNodeID) throws(JSCompileError)
    -> AssignmentTarget
  {
    var target = node
    while case .parenthesizedExpression(let inner) = tree[target].kind { target = inner }
    guard try isStrictGlobal(target) else { return try evaluateTarget(node) }
    let resolved = allocate()
    emit(.hasGlobalBinding(resolved, name(ofIdentifier: target)))
    return .strictGlobal(target, resolved: resolved)
  }

  /// Whether `node` is a name no binding declares, in strict mode code.
  func isStrictGlobal(_ node: JSNodeID) throws(JSCompileError) -> Bool {
    guard isStrict, case .identifier = tree[node].kind,
      let reference = analysis.reference(at: node)
    else { return false }
    if let binding = reference.binding, unit.placement(of: binding) != .callerVariable {
      return false
    }
    return try withScopes(of: node) == nil && outerBinding(ofIdentifier: node) == nil
  }

  /// A call as an assignment target, which the parser accepts only in
  /// sloppy mode: the call is made, and then the assignment throws a
  /// ReferenceError, before anything on its right is evaluated.
  ///
  /// ECMA-262 section 13.15.2 and the web-compat AssignmentTargetType:
  /// <https://tc39.es/ecma262/#sec-assignment-operators-runtime-semantics-evaluation>
  private mutating func compileCallTarget(_ node: JSNodeID) throws(JSCompileError) {
    let result = allocate()
    try compileCall(node, into: result)
    let message = constant(.string(Array("Invalid left-hand side in assignment".utf16)))
    emit(.throwReferenceError(message))
  }

  /// Reads a target that is written next. A computed key is converted once,
  /// before the read: GetValue makes the reference's name a property key,
  /// and PutValue uses it.
  mutating func readTarget(_ target: AssignmentTarget, into destination: Register)
    throws(JSCompileError)
  {
    switch target {
    case .identifier(let node): try compileIdentifier(node, into: destination)
    case .withIdentifier(let node, let object):
      try readDynamic(node, object: object, into: destination, orUndefined: false)
    case .property(let object, let name): emit(.getProperty(destination, object, name))
    case .indexed(let object, let key):
      emit(.toReferenceKey(key, key, object))
      emit(.getIndexed(destination, object, key))
    case .superProperty(let base, let key):
      emit(.toReferenceKey(key, key, base))
      emit(.getSuperProperty(destination, base, key))
    case .privateMember(let object, let name): emit(.getPrivate(destination, object, name))
    case .call: break
    case .strictGlobal(let node, _): try compileIdentifier(node, into: destination)
    }
  }

  mutating func writeTarget(_ target: AssignmentTarget, from value: Register, mode: WriteMode)
    throws(JSCompileError)
  {
    switch target {
    case .identifier(let node): try assignIdentifier(node, from: value, mode: mode)
    case .withIdentifier(let node, let object):
      try writeDynamic(node, object: object, from: value, mode: mode)
    case .property(let object, let name): emit(.setProperty(object, name, value))
    case .indexed(let object, let key): emit(.setIndexed(object, key, value))
    case .superProperty(let base, let key): emit(.setSuperProperty(base, key, value))
    case .privateMember(let object, let name): emit(.setPrivate(object, name, value))
    case .call: break
    case .strictGlobal(let node, let resolved):
      let toWrite = emitJump { .jumpIfTrue(resolved, $0) }
      let text = (namingName(of: node) ?? []) + Array(" is not defined".utf16)
      let message = constant(.string(text))
      emit(.throwReferenceError(message))
      bind(toWrite, to: here)
      emit(.setGlobal(name(ofIdentifier: node), value))
    }
  }

  mutating func compileAssignment(
    _ operation: JSAssignmentOperator,
    _ left: JSNodeID,
    _ right: JSNodeID,
    into destination: Register
  ) throws(JSCompileError) {
    noteLocation(of: left)
    switch tree[left].kind {
    case .objectPattern, .arrayPattern:
      try compileExpression(right, into: destination)
      try bindPattern(left, from: destination, mode: .assign)
      return
    default: break
    }
    let mark = nextRegister
    let target = try operation == .assign ? evaluateWrittenTarget(left) : evaluateTarget(left)
    let naming = namingName(of: left)
    if operation == .assign {
      try compileValue(right, named: naming, into: destination)
      try writeTarget(target, from: destination, mode: .assign)
    } else if operation.isLogical {
      try readTarget(target, into: destination)
      let toEnd = emitShortCircuit(Self.logicalOperator(of: operation), destination)
      try compileValue(right, named: naming, into: destination)
      try writeTarget(target, from: destination, mode: .assign)
      bind(toEnd, to: here)
    } else if let binary = Self.binaryOperator(of: operation) {
      try readTarget(target, into: destination)
      let value = try compileOperand(right)
      emit(Self.instruction(for: binary, destination, destination, value))
      try writeTarget(target, from: destination, mode: .assign)
    }
    release(to: mark)
  }

  /// The name an anonymous function assigned to `left` gets: only a bare
  /// identifier names it (`(a) = function () {}` does not).
  func namingName(of left: JSNodeID) -> [UInt16]? {
    guard case .identifier(let nameID) = tree[left].kind else { return nil }
    return Array(tree.name(nameID).utf16)
  }

  mutating func compileValue(_ node: JSNodeID, named: [UInt16]?, into destination: Register)
    throws(JSCompileError)
  {
    if let named {
      try compileNamed(node, name: named, into: destination)
    } else {
      try compileExpression(node, into: destination)
    }
  }

  static func logicalOperator(of operation: JSAssignmentOperator) -> JSLogicalOperator {
    switch operation {
    case .logicalAnd: .logicalAnd
    case .logicalOr: .logicalOr
    default: .nullishCoalescing
    }
  }

  /// `++` and `--`, prefix and postfix.
  mutating func compileUpdate(
    _ operation: JSUpdateOperator,
    _ argument: JSNodeID,
    isPrefix: Bool,
    into destination: Register
  ) throws(JSCompileError) {
    if let register = writableBindingRegister(argument) {
      // `increment` performs ToNumeric itself, so the old value is the only
      // thing the postfix form needs to keep.
      let source = isPrefix ? register : destination
      if !isPrefix { emit(.toNumeric(destination, register)) }
      emit(operation == .increment ? .increment(register, source) : .decrement(register, source))
      if isPrefix { emit(.move(destination, register)) }
      return
    }
    let mark = nextRegister
    let target = try evaluateTarget(argument)
    let oldValue = allocate()
    let newValue = allocate()
    try readTarget(target, into: oldValue)
    emit(.toNumeric(oldValue, oldValue))
    emit(operation == .increment ? .increment(newValue, oldValue) : .decrement(newValue, oldValue))
    try writeTarget(target, from: newValue, mode: .assign)
    emit(.move(destination, isPrefix ? newValue : oldValue))
    release(to: mark)
  }
}
