import JSParser

/// Object, array, and template literals.
extension FunctionCompiler {
  mutating func compileArray(_ elements: JSNodeList, into destination: Register)
    throws(JSCompileError)
  {
    emit(.newArray(destination))
    for element in tree[elements] {
      let mark = nextRegister
      switch tree[element].kind {
      case .elision: emit(.appendHole(destination))
      case .spreadElement(let argument):
        let value = try compileOperand(argument)
        emit(.appendSpread(destination, value))
      default:
        let value = try compileOperand(element)
        emit(.appendElement(destination, value))
      }
      release(to: mark)
    }
  }

  mutating func compileObject(_ properties: JSNodeList, into destination: Register)
    throws(JSCompileError)
  {
    emit(.newObject(destination))
    for property in tree[properties] {
      let mark = nextRegister
      switch tree[property].kind {
      case .spreadElement(let argument):
        let value = try compileOperand(argument)
        emit(.copyDataProperties(destination, value, value, 0))
      case .property(let key, let value, let kind, let flags):
        try compileProperty(key, value, kind, flags, of: destination)
      default: throw error("Unexpected object literal member", at: property)
      }
      release(to: mark)
    }
  }

  /// The key of a property that is not computed: an identifier, a string,
  /// or a number, whose name is known now.
  func staticKey(_ key: JSNodeID) -> [UInt16]? {
    switch tree[key].kind {
    case .identifier(let nameID): Array(tree.name(nameID).utf16)
    case .stringLiteral(let value): tree.string(value)
    case .privateName(let nameID): Array(("#" + tree.name(nameID)).utf16)
    default: nil
    }
  }

  private mutating func compileProperty(
    _ key: JSNodeID,
    _ value: JSNodeID,
    _ kind: JSPropertyKind,
    _ flags: JSPropertyFlags,
    of object: Register
  ) throws(JSCompileError) {
    let isComputed = flags.contains(.computed)
    let fixedKey = isComputed ? nil : staticKey(key)
    if kind == .initializer, !isComputed, !flags.contains(.shorthand), !flags.contains(.method),
      fixedKey == Array("__proto__".utf16)
    {
      let prototype = try compileOperand(value)
      emit(.setPrototypeFromLiteral(object, prototype))
      return
    }
    if kind == .initializer, let fixedKey {
      let function = allocate()
      let functionKind: FunctionKind = flags.contains(.method) ? .method : .normal
      try compileValue(value, named: fixedKey, kind: functionKind, into: function)
      if functionKind == .method { emit(.setHomeObject(function, object)) }
      emit(.defineField(object, name(fixedKey), function))
      return
    }
    let keyRegister = allocate()
    try compilePropertyKey(key, fixedKey: fixedKey, into: keyRegister)
    let function = allocate()
    switch kind {
    case .initializer:
      let functionKind: FunctionKind = flags.contains(.method) ? .method : .normal
      try compileValue(value, named: nil, kind: functionKind, into: function)
      if isAnonymousFunction(value) { emit(.setFunctionName(function, keyRegister)) }
      if functionKind == .method { emit(.setHomeObject(function, object)) }
      emit(.defineIndexedField(object, keyRegister, function))
    case .getter:
      try compileAccessor(
        value, kind: .getter, key: fixedKey, keyRegister: keyRegister, into: function)
      emit(.setHomeObject(function, object))
      emit(.defineGetter(object, keyRegister, function))
    case .setter:
      try compileAccessor(
        value, kind: .setter, key: fixedKey, keyRegister: keyRegister, into: function)
      emit(.setHomeObject(function, object))
      emit(.defineSetter(object, keyRegister, function))
    }
  }

  /// Evaluates a property key to a property key value.
  mutating func compilePropertyKey(_ key: JSNodeID, fixedKey: [UInt16]?, into destination: Register)
    throws(JSCompileError)
  {
    if let fixedKey {
      loadString(fixedKey, into: destination)
      return
    }
    try compileExpression(key, into: destination)
    emit(.toPropertyKey(destination, destination))
  }

  /// A value that may be a function made with a kind of its own (a method).
  private mutating func compileValue(
    _ value: JSNodeID,
    named: [UInt16]?,
    kind: FunctionKind,
    into destination: Register
  ) throws(JSCompileError) {
    if kind == .method, case .functionExpression(let function) = tree[value].kind {
      try compileFunction(value, function, name: named, kind: .method, into: destination)
    } else {
      try compileValue(value, named: named, into: destination)
    }
  }

  private mutating func compileAccessor(
    _ value: JSNodeID,
    kind: FunctionKind,
    key: [UInt16]?,
    keyRegister: Register,
    into destination: Register
  ) throws(JSCompileError) {
    guard case .functionExpression(let function) = tree[value].kind else {
      throw error("An accessor that is not a function", at: value)
    }
    let prefix = Array((kind == .getter ? "get " : "set ").utf16)
    try compileFunction(
      value, function, name: key.map { prefix + $0 }, kind: kind, into: destination)
    if key == nil { emit(.setFunctionName(destination, keyRegister)) }
  }

  mutating func compileTemplate(
    _ quasis: JSNodeList,
    _ expressions: JSNodeList,
    into destination: Register
  ) throws(JSCompileError) {
    let pieces = Array(tree[quasis])
    loadString(try cooked(pieces[0]), into: destination)
    for (index, expression) in tree[expressions].enumerated() {
      let mark = nextRegister
      let value = try compileOperand(expression)
      let text = allocate()
      emit(.toString(text, value))
      emit(.add(destination, destination, text))
      let next = try cooked(pieces[index + 1])
      if !next.isEmpty {
        loadString(next, into: text)
        emit(.add(destination, destination, text))
      }
      release(to: mark)
    }
  }

  private func cooked(_ piece: JSNodeID) throws(JSCompileError) -> [UInt16] {
    guard case .templateElement(let cooked, _, _) = tree[piece].kind, let cooked else {
      throw error("A template with an invalid escape", at: piece)
    }
    return tree.string(cooked)
  }
}
