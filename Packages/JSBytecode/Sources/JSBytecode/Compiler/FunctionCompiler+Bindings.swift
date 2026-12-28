import JSParser

/// How a write reaches its binding.
enum WriteMode {
  /// PutValue: an assignment, or a `var` initializer. Checks the temporal
  /// dead zone where needed and refuses to change a constant.
  case assign
  /// InitializeReferencedBinding: a declaration giving its binding its
  /// first value.
  case initialize
}

/// Reading and writing bindings by reference (ResolveBinding, GetValue, and
/// PutValue for identifiers).
extension FunctionCompiler {
  /// Evaluates an identifier reference into `destination`.
  mutating func compileIdentifier(
    _ node: JSNodeID,
    into destination: Register,
    orUndefined: Bool = false
  ) throws(JSCompileError) {
    if let scopes = try withScopes(of: node) {
      let mark = nextRegister
      let object = try resolveWithObject(node, through: scopes)
      try readDynamic(node, object: object, into: destination, orUndefined: orUndefined)
      release(to: mark)
      return
    }
    try compileStaticIdentifier(node, into: destination, orUndefined: orUndefined)
  }

  /// Evaluates an identifier reference from its binding, past any `with`.
  /// With `orUndefined`, an unresolvable name is undefined (`typeof`).
  mutating func compileStaticIdentifier(
    _ node: JSNodeID,
    into destination: Register,
    orUndefined: Bool
  ) throws(JSCompileError) {
    guard let reference = analysis.reference(at: node) else {
      throw error("An identifier that is not a reference", at: node)
    }
    guard let binding = reference.binding, unit.placement(of: binding) != .callerVariable else {
      if let outer = outerBinding(ofIdentifier: node) {
        readOuter(outer, into: destination)
        return
      }
      let nameIndex = name(ofIdentifier: node)
      emit(
        orUndefined
          ? .getGlobalOrUndefined(destination, nameIndex) : .getGlobal(destination, nameIndex))
      return
    }
    try readBinding(
      binding, into: destination, checked: unit.checkedReferences.contains(node), at: node)
  }

  /// The register a register-placed binding lives in, if `node` refers to
  /// one and needs no check: an operand that needs no copy.
  func bindingRegister(ofIdentifier node: JSNodeID) -> Register? {
    guard case .identifier = tree[node].kind, let reference = analysis.reference(at: node),
      !reference.isDynamic, let binding = reference.binding,
      !unit.checkedReferences.contains(node)
    else { return nil }
    return bindingRegisters[binding]
  }

  mutating func readBinding(
    _ binding: JSBindingID,
    into destination: Register,
    checked: Bool,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let bindingName = name(analysis[binding].name)
    switch unit.placement(of: binding) {
    case .global: emit(.getGlobal(destination, bindingName))
    case .callee: emit(.move(destination, .callee))
    case .callerVariable: try compileIdentifier(node, into: destination)
    case .register:
      guard let register = bindingRegisters[binding] else {
        throw error("A binding outside its scope", at: node)
      }
      if checked { emit(.checkInitialized(register, bindingName)) }
      if register != destination { emit(.move(destination, register)) }
    case .slot(let slot):
      guard let access = slotAccess(binding, slot: slot) else {
        throw error("A binding outside its scope", at: node)
      }
      emit(.getSlot(destination, access.environment, access.hops, access.slot))
      if analysis[binding].kind == .import {
        emit(.getImport(destination, bindingName))
      } else if checked {
        emit(.checkInitialized(destination, bindingName))
      }
    }
  }

  /// Writes `value` to the binding an identifier reference names.
  mutating func assignIdentifier(_ node: JSNodeID, from value: Register, mode: WriteMode)
    throws(JSCompileError)
  {
    if let scopes = try withScopes(of: node) {
      let mark = nextRegister
      let object = try resolveWithObject(node, through: scopes)
      try writeDynamic(node, object: object, from: value, mode: mode)
      release(to: mark)
      return
    }
    try assignStaticIdentifier(node, from: value, mode: mode)
  }

  /// Writes `value` to an identifier's binding, past any `with`.
  mutating func assignStaticIdentifier(_ node: JSNodeID, from value: Register, mode: WriteMode)
    throws(JSCompileError)
  {
    guard let reference = analysis.reference(at: node) else {
      if let binding = analysis.binding(declaredBy: node) {
        try writeBinding(binding, from: value, mode: mode, at: node)
        return
      }
      throw error("An identifier that is not a reference", at: node)
    }
    guard let binding = reference.binding, unit.placement(of: binding) != .callerVariable else {
      writeOuterOrGlobal(node, from: value)
      return
    }
    try writeBinding(binding, from: value, mode: mode, at: node)
  }

  /// Writes a name past every `with`: the caller's binding of a direct
  /// eval, or the global.
  mutating func writeOuterOrGlobal(_ node: JSNodeID, from value: Register) {
    if let outer = outerBinding(ofIdentifier: node) {
      writeOuter(outer, from: value)
      return
    }
    emit(.setGlobal(name(ofIdentifier: node), value))
  }

  mutating func writeBinding(
    _ binding: JSBindingID,
    from value: Register,
    mode: WriteMode,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let kind = analysis[binding].kind
    let bindingName = name(analysis[binding].name)
    let checked = mode == .assign && unit.checkedReferences.contains(node)
    switch unit.placement(of: binding) {
    case .global:
      if mode == .initialize && kind.isLexical {
        emit(.initializeGlobalLexical(bindingName, value))
      } else {
        emit(.setGlobal(bindingName, value))
      }
      return
    case .callee:
      if isStrict { emit(.throwConstantAssignment(bindingName)) }
      return
    case .callerVariable:
      try writeCallerVariable(node, from: value, mode: mode)
      return
    case .register, .slot: break
    }
    if mode == .assign, try refusesAssignment(binding, checked: checked, at: node) { return }
    try store(value, in: binding, checked: checked, at: node)
  }

  /// Emits the error an assignment to an immutable binding throws, after its
  /// temporal dead zone check. Returns true if the binding is immutable.
  private mutating func refusesAssignment(_ binding: JSBindingID, checked: Bool, at node: JSNodeID)
    throws(JSCompileError) -> Bool
  {
    let kind = analysis[binding].kind
    switch kind {
    case .awaitUsing, .className, .const, .functionName, .import, .using: break
    default: return false
    }
    let bindingName = name(analysis[binding].name)
    if checked {
      let mark = nextRegister
      try readBinding(binding, into: allocate(), checked: true, at: node)
      release(to: mark)
    }
    if kind != .functionName || isStrict { emit(.throwConstantAssignment(bindingName)) }
    return true
  }

  private mutating func store(
    _ value: Register,
    in binding: JSBindingID,
    checked: Bool,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let bindingName = name(analysis[binding].name)
    if case .slot(let slot) = unit.placement(of: binding) {
      guard let access = slotAccess(binding, slot: slot) else {
        throw error("A binding outside its scope", at: node)
      }
      if checked {
        let mark = nextRegister
        let current = allocate()
        emit(.getSlot(current, access.environment, access.hops, access.slot))
        emit(.checkInitialized(current, bindingName))
        release(to: mark)
      }
      emit(.setSlot(access.environment, access.hops, access.slot, value))
      return
    }
    guard let register = bindingRegisters[binding] else {
      throw error("A binding outside its scope", at: node)
    }
    if checked { emit(.checkInitialized(register, bindingName)) }
    if register != value { emit(.move(register, value)) }
  }
}
