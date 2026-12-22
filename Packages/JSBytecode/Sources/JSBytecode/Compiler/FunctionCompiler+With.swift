import JSParser

/// The `with` statement (ECMA-262 section 14.11) and the references it may
/// intercept. A `with` scope keeps its object in the one slot of its
/// environment; a dynamic reference asks each `with` object between it and
/// its binding, innermost first, and falls back to the binding.
extension FunctionCompiler {
  mutating func compileWith(_ node: JSNodeID, _ object: JSNodeID, _ body: JSNodeID)
    throws(JSCompileError)
  {
    let mark = nextRegister
    let value = allocate()
    try compileExpression(object, into: value)
    noteLocation(of: node)
    emit(.toObject(value, value))
    if let completion { emit(.loadUndefined(completion)) }
    let scopes = enterScopes(openedBy: node)
    if let environment = openEnvironments.last?.register {
      emit(.setSlot(environment, 0, 0, value))
    }
    try compileStatement(body)
    leaveScopes(scopes)
    release(to: mark)
  }

  /// The `with` scopes an identifier reference passes on its way to its
  /// binding, innermost first; nil if no `with` can intercept it.
  ///
  /// A sloppy direct `eval` at a Script's top level declares its `var`s in
  /// the global environment, where every reference that reaches it already
  /// looks names up, so it intercepts nothing.
  func withScopes(of node: JSNodeID) throws(JSCompileError) -> [JSScopeID]? {
    guard let reference = analysis.reference(at: node), reference.isDynamic else { return nil }
    let bindingScope = reference.binding.map { analysis[$0].scope }
    var scopes: [JSScopeID] = []
    var current: JSScopeID? = reference.scope
    while let scope = current, scope != bindingScope {
      if analysis[scope].flags.contains(.sloppyDirectEval), analysis[scope].kind != .script {
        throw error("Direct eval is not supported yet", at: node)
      }
      if analysis[scope].kind == .with { scopes.append(scope) }
      current = analysis[scope].parent
    }
    return scopes.isEmpty ? nil : scopes
  }

  /// ResolveBinding through the `with` objects: a new register holding the
  /// object that has the binding, or undefined if none has.
  mutating func resolveWithObject(_ node: JSNodeID, through scopes: [JSScopeID])
    throws(JSCompileError) -> Register
  {
    let object = allocate()
    emit(.loadUndefined(object))
    let bindingName = name(ofIdentifier: node)
    var found: [Int] = []
    for (position, scope) in scopes.enumerated() {
      guard let environment = environmentAccess(of: scope) else {
        throw error("A with statement outside its scope", at: node)
      }
      let mark = nextRegister
      let candidate = allocate()
      emit(.getSlot(candidate, environment.environment, environment.hops, 0))
      emit(.resolveWithBinding(object, candidate, bindingName))
      release(to: mark)
      if position < scopes.count - 1 {
        found.append(emitJump { .jumpIfNotUndefined(object, $0) })
      }
    }
    bind(found, to: here)
    return object
  }

  /// GetValue of a reference resolved by `resolveWithObject`. With
  /// `orUndefined`, an unresolvable name is undefined (`typeof`).
  mutating func readDynamic(
    _ node: JSNodeID,
    object: Register,
    into destination: Register,
    orUndefined: Bool
  ) throws(JSCompileError) {
    let toStatic = emitJump { .jumpIfUndefined(object, $0) }
    emit(.getWithBinding(destination, object, name(ofIdentifier: node)))
    let toEnd = emitJump { .jump($0) }
    bind(toStatic, to: here)
    try compileStaticIdentifier(node, into: destination, orUndefined: orUndefined)
    bind(toEnd, to: here)
  }

  /// PutValue to a reference resolved by `resolveWithObject`.
  mutating func writeDynamic(
    _ node: JSNodeID,
    object: Register,
    from value: Register,
    mode: WriteMode
  ) throws(JSCompileError) {
    let toStatic = emitJump { .jumpIfUndefined(object, $0) }
    emit(.setWithBinding(object, name(ofIdentifier: node), value))
    let toEnd = emitJump { .jump($0) }
    bind(toStatic, to: here)
    try assignStaticIdentifier(node, from: value, mode: mode)
    bind(toEnd, to: here)
  }

  /// `delete name` for a name a `with` may intercept.
  mutating func compileDynamicDelete(
    _ node: JSNodeID,
    through scopes: [JSScopeID],
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let object = try resolveWithObject(node, through: scopes)
    let toStatic = emitJump { .jumpIfUndefined(object, $0) }
    emit(.deleteProperty(destination, object, name(ofIdentifier: node)))
    let toEnd = emitJump { .jump($0) }
    bind(toStatic, to: here)
    if analysis.reference(at: node)?.binding == nil {
      emit(.deleteGlobal(destination, name(ofIdentifier: node)))
    } else {
      emit(.loadBoolean(destination, false))
    }
    bind(toEnd, to: here)
    release(to: mark)
  }

  /// The register holding a scope's environment, reached from here: the
  /// first slot of a `with` scope's is its object.
  mutating func environmentAccess(of scope: JSScopeID) -> SlotAccess? {
    if let open = openEnvironments.last(where: { $0.scope == scope }) {
      return SlotAccess(environment: open.register, hops: 0, slot: 0)
    }
    guard let hops = outerScopes.firstIndex(of: scope) else { return nil }
    usesClosureEnvironment = true
    return SlotAccess(environment: closureEnvironment, hops: UInt16(hops), slot: 0)
  }
}
