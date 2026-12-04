import JSParser

/// A static field or block, run once the class's own name is bound.
private struct StaticElement {
  /// The key of a field; nil for a static block.
  var key: Register?
  /// The initializer or block, as a method of the constructor; nil for a
  /// field without an initializer.
  var function: Register?
}

/// Classes: ClassDefinitionEvaluation (ECMA-262 section 15.7.14), without
/// private names yet.
extension FunctionCompiler {
  /// Compiles a class declaration or expression into `destination`.
  mutating func compileClass(
    _ node: JSNodeID,
    _ parts: JSClass,
    name explicitName: [UInt16]?,
    into destination: Register
  ) throws(JSCompileError) {
    try checkNoPrivateNames(parts)
    let mark = nextRegister
    let scopes = enterScopes(openedBy: node)
    let first = allocate(2)
    if let superclass = parts.superclass {
      try compileExpression(superclass, into: first.advanced(by: 1))
    } else {
      emit(.loadEmpty(first.advanced(by: 1)))
    }
    let className =
      parts.name.map { Array(tree[$0].nameText(in: tree).utf16) } ?? explicitName ?? []
    let constructor = try compileConstructor(parts, name: className)
    emit(.createClass(first, constructor, currentEnvironment()))
    var statics: [StaticElement] = []
    let fields = try compileElements(parts.body, first, &statics)
    if let fields { emit(.setClassFields(first, fields)) }
    if let nameNode = parts.name, let binding = innerNameBinding(of: node) {
      try writeBinding(binding, from: first, mode: .initialize, at: nameNode)
    }
    for element in statics {
      try runStatic(key: element.key, function: element.function, on: first)
    }
    emit(.move(destination, first))
    leaveScopes(scopes)
    release(to: mark)
  }

  private func checkNoPrivateNames(_ parts: JSClass) throws(JSCompileError) {
    for element in tree[parts.body] {
      let key: JSNodeID
      switch tree[element].kind {
      case .methodDefinition(let elementKey, _, _, _), .propertyDefinition(let elementKey, _, _):
        key = elementKey
      default: continue
      }
      if case .privateName = tree[key].kind {
        throw error("Private names are not supported yet", at: key)
      }
    }
  }

  /// The constructor's code: the `constructor` method, or a default one.
  private mutating func compileConstructor(_ parts: JSClass, name: [UInt16])
    throws(JSCompileError) -> FunctionIndex
  {
    let isDerived = parts.superclass != nil
    for element in tree[parts.body] {
      guard case .methodDefinition(_, let value, .constructor, _) = tree[element].kind,
        case .functionExpression(let function) = tree[value].kind
      else { continue }
      return try compileFunctionCode(
        value, function, name: name, kind: .classConstructor, isDerived: isDerived)
    }
    var block = CodeBlock(kind: .classConstructor)
    block.name = name
    block.flags = isDerived ? [.strict, .constructor, .derived] : [.strict, .constructor]
    // A default derived constructor passes its arguments on as a list, not
    // through the array iterator: they arrive as a rest array in r4, the
    // spread operand of a `super` call whose first register is r2.
    block.registerCount = 5
    if isDerived { block.restRegister = Register(4) }
    block.instructions =
      isDerived
      ? [
        .superCallWithSpread(Register(2), Register(2)), .loadUndefined(Register(2)),
        .return(Register(2)),
      ]
      : [.initializeFields, .loadUndefined(Register(2)), .return(Register(2))]
    code.functions.append(block)
    return FunctionIndex(UInt32(code.functions.count - 1))
  }

  /// Methods go on the prototype or the constructor at once; instance
  /// fields into an array for [[Fields]]; static fields and blocks into
  /// `statics`, for after the name is bound. Returns the fields array, if
  /// there are instance fields.
  private mutating func compileElements(
    _ body: JSNodeList,
    _ first: Register,
    _ statics: inout [StaticElement]
  ) throws(JSCompileError) -> Register? {
    var fields: Register?
    for element in tree[body] {
      switch tree[element].kind {
      case .methodDefinition(let key, let value, let kind, let flags) where kind != .constructor:
        let target = flags.contains(.isStatic) ? first : first.advanced(by: 1)
        try compileClassMethod(key, value, kind, flags, on: target)
      case .propertyDefinition(let key, let value, let flags):
        let keyRegister = allocate()
        try compileClassKey(key, flags, into: keyRegister)
        let initializer = try value.map { value throws(JSCompileError) in
          try compileFieldInitializer(element, value, key: keyRegister, flags)
        }
        if flags.contains(.isStatic) {
          statics.append(StaticElement(key: keyRegister, function: initializer))
        } else {
          if let initializer { emit(.setHomeObject(initializer, first.advanced(by: 1))) }
          let array = fields ?? allocate()
          if fields == nil { emit(.newArray(array)) }
          fields = array
          emit(.appendElement(array, keyRegister))
          let function = initializer ?? allocate()
          if initializer == nil { emit(.loadUndefined(function)) }
          emit(.appendElement(array, function))
        }
      case .staticBlock:
        statics.append(StaticElement(key: nil, function: try compileStaticBlock(element)))
      default: break
      }
    }
    return fields
  }

  private mutating func compileClassKey(
    _ key: JSNodeID, _ flags: JSClassElementFlags, into register: Register
  )
    throws(JSCompileError)
  {
    let fixedKey = flags.contains(.computed) ? nil : staticKey(key)
    try compilePropertyKey(key, fixedKey: fixedKey, into: register)
  }

  private mutating func compileClassMethod(
    _ key: JSNodeID,
    _ value: JSNodeID,
    _ kind: JSMethodKind,
    _ flags: JSClassElementFlags,
    on target: Register
  ) throws(JSCompileError) {
    guard case .functionExpression(let function) = tree[value].kind else { return }
    let mark = nextRegister
    let keyRegister = allocate()
    try compileClassKey(key, flags, into: keyRegister)
    let fixedKey = flags.contains(.computed) ? nil : staticKey(key)
    let functionKind: FunctionKind =
      switch kind {
      case .getter: .getter
      case .setter: .setter
      default: .method
      }
    let prefix = Array((kind == .getter ? "get " : kind == .setter ? "set " : "").utf16)
    let closure = allocate()
    try compileFunction(
      value, function, name: fixedKey.map { prefix + $0 }, kind: functionKind, into: closure)
    if fixedKey == nil { emit(.setFunctionName(closure, keyRegister)) }
    let code: UInt8 = kind == .getter ? 1 : kind == .setter ? 2 : 0
    emit(.defineClassMethod(target, keyRegister, closure, code))
    release(to: mark)
  }
}
