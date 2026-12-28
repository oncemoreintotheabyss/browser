import JSParser

/// A static field or block, run once the class's own name is bound.
private struct StaticElement {
  /// The key of a field; nil for a static block.
  var key: Register?
  /// The initializer or block, as a method of the constructor; nil for a
  /// field without an initializer.
  var function: Register?
  /// Whether the key is a Private Name.
  var isPrivate = false
}

/// Classes: ClassDefinitionEvaluation (ECMA-262 section 15.7.14).
extension FunctionCompiler {
  /// Compiles a class declaration or expression into `destination`.
  mutating func compileClass(
    _ node: JSNodeID,
    _ parts: JSClass,
    name explicitName: [UInt16]?,
    into destination: Register
  ) throws(JSCompileError) {
    if isDecorated(node, parts) {
      throw error("Decorators are not supported yet", at: node)
    }
    guard !isStrict else {
      try compileClassBody(node, parts, name: explicitName, into: destination)
      return
    }
    // All parts of a class are strict mode code (11.2.2), the heritage and
    // computed keys compiled here among them.
    let start = UInt32(code.instructions.count)
    isStrict = true
    try compileClassBody(node, parts, name: explicitName, into: destination)
    isStrict = false
    code.strictRanges.append(
      InstructionRange(start: start, end: UInt32(code.instructions.count)))
  }

  private mutating func compileClassBody(
    _ node: JSNodeID,
    _ parts: JSClass,
    name explicitName: [UInt16]?,
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let scopes = enterScopes(openedBy: node)
    try createPrivateNames(of: node)
    let first = allocate(2)
    if let superclass = parts.superclass {
      try compileExpression(superclass, into: first.advanced(by: 1))
    } else {
      emit(.loadEmpty(first.advanced(by: 1)))
    }
    let className =
      parts.name.map { Array(tree[$0].nameText(in: tree).utf16) } ?? explicitName ?? []
    let constructor = try compileConstructor(node, parts, name: className)
    emit(.createClass(first, constructor, currentEnvironment()))
    var statics: [StaticElement] = []
    let fields = try compileElements(parts.body, first, &statics)
    if let fields { emit(.setClassFields(first, fields)) }
    if let nameNode = parts.name, let binding = innerNameBinding(of: node) {
      try writeBinding(binding, from: first, mode: .initialize, at: nameNode)
    }
    for element in statics {
      try runStatic(
        key: element.key, function: element.function, isPrivate: element.isPrivate, on: first)
    }
    emit(.move(destination, first))
    leaveScopes(scopes)
    release(to: mark)
  }

  /// Whether the class or one of its elements has decorators, which are not compiled yet.
  private func isDecorated(_ node: JSNodeID, _ parts: JSClass) -> Bool {
    !tree.decorators(of: node).isEmpty
      || tree[parts.body].contains { !tree.decorators(of: $0).isEmpty }
  }

  /// The constructor's code: the `constructor` method, or a default one.
  private mutating func compileConstructor(_ node: JSNodeID, _ parts: JSClass, name: [UInt16])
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
    block.sourceText = unit.sourceText(of: node)
    block.flags = isDerived ? [.strict, .constructor, .derived] : [.strict, .constructor]
    // A default derived constructor passes its arguments on as a list, not
    // through the array iterator: they arrive as a rest array in r4, the
    // spread operand of a `super` call whose first register is r2.
    block.registerCount = 5
    if isDerived { block.restRegister = Register(4) }
    block.instructions =
      isDerived
      ? [
        .getSuperConstructor(Register(2)), .superCallWithSpread(Register(2), Register(2)),
        .loadUndefined(Register(2)), .return(Register(2)),
      ]
      : [.initializeFields, .loadUndefined(Register(2)), .return(Register(2))]
    code.functions.append(block)
    return FunctionIndex(UInt32(code.functions.count - 1))
  }

  /// Private methods first, then public methods on the prototype or the
  /// constructor at once; instance fields into an array for [[Fields]];
  /// static fields and blocks into `statics`, for after the name is bound.
  /// Returns the fields array, if there are instance fields or private
  /// methods.
  private mutating func compileElements(
    _ body: JSNodeList,
    _ first: Register,
    _ statics: inout [StaticElement]
  ) throws(JSCompileError) -> Register? {
    var fields = try compilePrivateMethods(body, first)
    for element in tree[body] {
      switch tree[element].kind {
      case .methodDefinition(let key, let value, let kind, let flags)
      where kind != .constructor && !Self.isPrivateName(tree[key].kind):
        let target = flags.contains(.isStatic) ? first : first.advanced(by: 1)
        try compileClassMethod(key, value, kind, flags, on: target)
      case .propertyDefinition(let key, let value, let flags):
        let keyRegister = allocate()
        try compileClassKey(key, flags, into: keyRegister)
        let initializer = try value.map { value throws(JSCompileError) in
          try compileFieldInitializer(element, value, key: keyRegister, flags)
        }
        if flags.contains(.isStatic) {
          let isPrivate = Self.isPrivateName(tree[key].kind)
          let field = StaticElement(key: keyRegister, function: initializer, isPrivate: isPrivate)
          statics.append(field)
        } else {
          if let initializer { emit(.setHomeObject(initializer, first.advanced(by: 1))) }
          let array = fieldsArray(&fields)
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

  /// The array for [[Fields]], made the first time one is needed.
  mutating func fieldsArray(_ fields: inout Register?) -> Register {
    if let fields { return fields }
    let array = allocate()
    emit(.newArray(array))
    fields = array
    return array
  }

  /// A class element's key: a property key, or a Private Name.
  private mutating func compileClassKey(
    _ key: JSNodeID, _ flags: JSClassElementFlags, into register: Register
  )
    throws(JSCompileError)
  {
    if Self.isPrivateName(tree[key].kind) {
      try compilePrivateName(key, into: register)
      return
    }
    let fixedKey = flags.contains(.computed) ? nil : staticKey(key)
    try compilePropertyKey(key, fixedKey: fixedKey, into: register)
  }

  mutating func compileClassMethod(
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
    if Self.isPrivateName(tree[key].kind) {
      emit(.definePrivateMethod(target, keyRegister, closure, code))
    } else {
      emit(.defineClassMethod(target, keyRegister, closure, code))
    }
    release(to: mark)
  }
}
