import JSParser

/// Property access, calls, `new`, and optional chains.
extension FunctionCompiler {
  mutating func compileMember(_ node: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    guard
      case .memberExpression(let object, let property, let isComputed, let isOptional) =
        tree[node].kind
    else { return }
    try checkSupportedMember(object, property)
    if Self.isSuper(tree[object].kind) {
      try compileSuperProperty(property, isComputed: isComputed, into: destination)
      return
    }
    let mark = nextRegister
    let base = try compileOperand(object, before: isComputed ? tree[property].range : nil)
    if isOptional { chainExits[chainExits.count - 1].append(emitJump { .jumpIfNullish(base, $0) }) }
    noteLocation(of: node)
    if isComputed {
      let key = try compileOperand(property)
      noteLocation(of: node)
      emit(.getIndexed(destination, base, key))
    } else {
      emit(.getProperty(destination, base, name(ofIdentifier: property)))
    }
    release(to: mark)
  }

  static func isSuper(_ kind: JSNodeKind) -> Bool {
    if case .superExpression = kind { return true }
    return false
  }

  func checkSupportedMember(_ object: JSNodeID, _ property: JSNodeID) throws(JSCompileError) {
    if case .privateName = tree[property].kind {
      throw error("Private names are not supported yet", at: property)
    }
  }

  /// An optional chain: every `?.` in it jumps to the end, where the value
  /// is undefined.
  mutating func compileChain(_ expression: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    chainExits.append([])
    try compileExpression(expression, into: destination)
    let exits = chainExits.removeLast()
    guard !exits.isEmpty else { return }
    let toEnd = emitJump { .jump($0) }
    bind(exits, to: here)
    emit(.loadUndefined(destination))
    bind(toEnd, to: here)
  }

  mutating func compileCall(_ node: JSNodeID, into destination: Register) throws(JSCompileError) {
    guard case .callExpression(let callee, let arguments, let isOptional) = tree[node].kind else {
      return
    }
    let mark = nextRegister
    let hasSpread = tree[arguments].contains { Self.isSpread(tree[$0].kind) }
    let first = allocate(hasSpread ? 3 : 2 + Int(arguments.count))
    if Self.isSuper(tree[callee].kind) {
      try compileArguments(arguments, from: first.advanced(by: 2), spread: hasSpread)
      noteLocation(of: node)
      emit(
        hasSpread
          ? .superCallWithSpread(destination, first)
          : .superCall(destination, first, UInt16(arguments.count)))
      release(to: mark)
      return
    }
    try compileCallee(callee, into: first)
    if isOptional {
      chainExits[chainExits.count - 1].append(emitJump { .jumpIfNullish(first, $0) })
    }
    try compileArguments(arguments, from: first.advanced(by: 2), spread: hasSpread)
    noteLocation(of: node)
    if hasSpread {
      emit(.callWithSpread(destination, first))
    } else {
      emit(.call(destination, first, UInt16(arguments.count)))
    }
    release(to: mark)
  }

  /// Puts the function in `first` and the `this` value in the register after
  /// it: the base object for a property reference, undefined otherwise
  /// (EvaluateCall's thisValue).
  private mutating func compileCallee(_ callee: JSNodeID, into first: Register)
    throws(JSCompileError)
  {
    var inner = callee
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    guard
      case .memberExpression(let object, let property, let isComputed, let isOptional) =
        tree[inner].kind
    else {
      try compileExpression(callee, into: first)
      emit(.loadUndefined(first.advanced(by: 1)))
      return
    }
    try checkSupportedMember(object, property)
    let thisValue = first.advanced(by: 1)
    if Self.isSuper(tree[object].kind) {
      compileThis(into: thisValue)
      try compileSuperProperty(property, isComputed: isComputed, into: first)
      return
    }
    try compileExpression(object, into: thisValue)
    if isOptional {
      chainExits[chainExits.count - 1].append(emitJump { .jumpIfNullish(thisValue, $0) })
    }
    noteLocation(of: inner)
    if isComputed {
      let mark = nextRegister
      let key = try compileOperand(property)
      emit(.getIndexed(first, thisValue, key))
      release(to: mark)
    } else {
      emit(.getProperty(first, thisValue, name(ofIdentifier: property)))
    }
  }

  /// Evaluates arguments into consecutive registers from `first`, or, with
  /// a spread among them, into one array in `first`.
  mutating func compileArguments(_ arguments: JSNodeList, from first: Register, spread: Bool)
    throws(JSCompileError)
  {
    guard spread else {
      for (offset, argument) in tree[arguments].enumerated() {
        try compileExpression(argument, into: first.advanced(by: offset))
      }
      return
    }
    emit(.newArray(first))
    for argument in tree[arguments] {
      let mark = nextRegister
      if case .spreadElement(let inner) = tree[argument].kind {
        let value = try compileOperand(inner)
        emit(.appendSpread(first, value))
      } else {
        let value = try compileOperand(argument)
        emit(.appendElement(first, value))
      }
      release(to: mark)
    }
  }

  static func isSpread(_ kind: JSNodeKind) -> Bool {
    if case .spreadElement = kind { return true }
    return false
  }

  mutating func compileNew(
    _ callee: JSNodeID,
    _ arguments: JSNodeList,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let mark = nextRegister
    let hasSpread = tree[arguments].contains { Self.isSpread(tree[$0].kind) }
    let first = allocate(hasSpread ? 3 : 2 + Int(arguments.count))
    try compileExpression(callee, into: first)
    try compileArguments(arguments, from: first.advanced(by: 2), spread: hasSpread)
    noteLocation(of: node)
    if hasSpread {
      emit(.constructWithSpread(destination, first))
    } else {
      emit(.construct(destination, first, UInt16(arguments.count)))
    }
    release(to: mark)
  }
}
