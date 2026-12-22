import JSParser

/// What to undo when leaving the scopes a node opened.
struct ScopeMark {
  var nextRegister: UInt16
  var openEnvironmentCount: Int
  var bindings: [JSBindingID]
}

/// Entering and leaving scopes: registers for the bindings placed in
/// registers, an environment for the scopes with captured bindings, and the
/// temporal dead zone.
extension FunctionCompiler {
  /// Enters every scope `node` opens, outermost first.
  mutating func enterScopes(openedBy node: JSNodeID) -> ScopeMark {
    enterScopes(analysis.scopes(openedBy: node))
  }

  /// Enters `scopes`, outermost first.
  mutating func enterScopes(_ scopes: [JSScopeID]) -> ScopeMark {
    let mark = ScopeMark(
      nextRegister: nextRegister, openEnvironmentCount: openEnvironments.count, bindings: [])
    var entered = mark
    for scope in scopes {
      entered.bindings.append(contentsOf: enter(scope))
    }
    return entered
  }

  /// Leaves the scopes entered since `mark`, freeing their registers.
  mutating func leaveScopes(_ mark: ScopeMark) {
    for binding in mark.bindings { bindingRegisters[binding] = nil }
    openEnvironments.removeSubrange(mark.openEnvironmentCount...)
    release(to: mark.nextRegister)
  }

  /// Enters one scope. Bindings that already have a register (parameters
  /// living in their argument registers) keep it. Returns the bindings given
  /// registers.
  mutating func enter(_ scope: JSScopeID) -> [JSBindingID] {
    var assigned: [JSBindingID] = []
    for binding in analysis[scope].bindings
    where unit.placement(of: binding) == .register && bindingRegisters[binding] == nil {
      bindingRegisters[binding] = allocate()
      assigned.append(binding)
    }
    let slotCount = unit.slotCount(of: scope)
    if slotCount > 0 {
      let parent = currentEnvironment()
      let environment = allocate()
      emit(.createEnvironment(environment, parent, UInt16(slotCount)))
      openEnvironments.append(OpenEnvironment(scope: scope, register: environment))
    }
    for binding in assigned where unit.checkedBindings.contains(binding) {
      if let register = bindingRegisters[binding] { emit(.loadEmpty(register)) }
    }
    return assigned
  }

  /// The register holding the innermost environment: the one a closure made
  /// here closes over, and the parent of a new one.
  mutating func currentEnvironment() -> Register {
    if let innermost = openEnvironments.last { return innermost.register }
    usesClosureEnvironment = true
    return closureEnvironment
  }

  /// The scopes a function made here sees through its [[Environment]],
  /// innermost first.
  func environmentChain() -> [JSScopeID] {
    openEnvironments.reversed().map(\.scope) + outerScopes
  }

  /// Where a binding placed in an environment slot can be reached from here.
  mutating func slotAccess(_ binding: JSBindingID, slot: UInt16) -> SlotAccess? {
    let scope = analysis[binding].scope
    if let open = openEnvironments.last(where: { $0.scope == scope }) {
      return SlotAccess(environment: open.register, hops: 0, slot: slot)
    }
    guard let hops = outerScopes.firstIndex(of: scope) else { return nil }
    usesClosureEnvironment = true
    return SlotAccess(environment: closureEnvironment, hops: UInt16(hops), slot: slot)
  }

  /// Makes the closures of the functions declared directly in a statement
  /// list and initializes their bindings, in order, so a later declaration
  /// of the same name wins (InstantiateFunctionObject in the declaration
  /// instantiation of functions, blocks, and Scripts).
  mutating func hoistFunctions(in statements: some Sequence<JSNodeID>) throws(JSCompileError) {
    for statement in statements {
      var declaration = statement
      while case .labeledStatement(_, let body) = tree[declaration].kind { declaration = body }
      guard case .functionDeclaration(let function) = tree[declaration].kind,
        let nameNode = function.name, let binding = analysis.binding(declaredBy: nameNode)
      else { continue }
      let mark = nextRegister
      let closure = allocate()
      try compileFunction(declaration, function, name: nil, into: closure)
      if unit.placement(of: binding) == .global {
        emit(.defineGlobalFunction(name(ofIdentifier: nameNode), closure))
      } else {
        try writeBinding(binding, from: closure, mode: .initialize, at: nameNode)
      }
      release(to: mark)
    }
  }
}

/// A slot of an environment, reached from a register holding an environment
/// by going up `hops` parents.
struct SlotAccess {
  var environment: Register
  var hops: UInt16
  var slot: UInt16
}
