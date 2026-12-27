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
    if Self.isSuper(tree[object].kind) {
      try compileSuperProperty(property, isComputed: isComputed, into: destination)
      return
    }
    let mark = nextRegister
    let base = try compileOperand(object, before: isComputed ? tree[property].range : nil)
    if isOptional { chainExits[chainExits.count - 1].append(emitJump { .jumpIfNullish(base, $0) }) }
    noteLocation(of: node)
    if Self.isPrivateName(tree[property].kind) {
      try compilePrivateMember(property, of: base, into: destination)
    } else if isComputed {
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

  /// A parenthesized optional chain as a callee, `(a?.b)()`: the chain's
  /// reference keeps its base as `this`, and a short-circuit leaves both
  /// the function and `this` undefined.
  mutating func compileChainCallee(_ expression: JSNodeID, into first: Register)
    throws(JSCompileError)
  {
    chainExits.append([])
    try compileCallee(expression, into: first)
    let exits = chainExits.removeLast()
    guard !exits.isEmpty else { return }
    let toEnd = emitJump { .jump($0) }
    bind(exits, to: here)
    emit(.loadUndefined(first))
    emit(.loadUndefined(first.advanced(by: 1)))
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
      emit(.getSuperConstructor(first))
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
    let isDirectEval = isDirectEvalCall(callee: callee, isOptional: isOptional)
    if hasSpread, isDirectEval {
      emit(.directEvalWithSpread(destination, first, directEvalSite()))
    } else if hasSpread {
      emit(.callWithSpread(destination, first))
    } else if isDirectEval {
      emit(.directEval(destination, first, UInt16(arguments.count), directEvalSite()))
    } else {
      emit(.call(destination, first, UInt16(arguments.count)))
    }
    release(to: mark)
  }

  /// Puts the function in `first` and the `this` value in the register after
  /// it: the base object for a property reference, undefined otherwise
  /// (EvaluateCall's thisValue).
  mutating func compileCallee(_ callee: JSNodeID, into first: Register)
    throws(JSCompileError)
  {
    var inner = callee
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    if case .chainExpression(let expression) = tree[inner].kind {
      try compileChainCallee(expression, into: first)
      return
    }
    guard
      case .memberExpression(let object, let property, let isComputed, let isOptional) =
        tree[inner].kind
    else {
      if let scopes = try withScopes(of: inner) {
        // A function found in a `with` object is called with the object as
        // `this` (WithBaseObject); the resolved register is undefined
        // otherwise.
        let mark = nextRegister
        let object = try resolveWithObject(
          inner, through: scopes, thisValue: first.advanced(by: 1))
        try readDynamic(inner, object: object, into: first, orUndefined: false)
        release(to: mark)
        return
      }
      try compileExpression(callee, into: first)
      emit(.loadUndefined(first.advanced(by: 1)))
      return
    }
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
    if Self.isPrivateName(tree[property].kind) {
      try compilePrivateMember(property, of: thisValue, into: first)
    } else if isComputed {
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
