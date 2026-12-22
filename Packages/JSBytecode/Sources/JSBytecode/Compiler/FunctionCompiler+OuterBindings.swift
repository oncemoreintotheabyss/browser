import JSParser

/// A `with` scope a reference passes: one of the tree's, or, in direct
/// eval code, one of its caller's.
enum WithScope: Equatable {
  case local(JSScopeID)
  /// The `with` at this depth of the direct eval site's scopes.
  case outer(depth: Int)
}

/// A binding of a direct eval's caller, at a depth of its site's scopes.
struct OuterBinding {
  var depth: Int
  var binding: DirectEvalBinding
}

extension CompilationUnit {
  /// Whether the tree's top-level variable environment is the global
  /// environment: always but for direct eval code in a function.
  var rootDeclaresVariablesGlobally: Bool {
    directEvalSite?.declaresVariablesGlobally ?? true
  }
}

/// Direct eval code's references to its caller's bindings: a name no scope
/// of the tree declares is looked for in the site's scopes, innermost
/// first, and reached through the eval code's [[Environment]], which is the
/// environment in the site's register.
extension FunctionCompiler {
  /// The caller's `with` scopes in front of the binding of `name`.
  func outerWithScopes(named name: [UInt16]) -> [WithScope] {
    guard let site = unit.directEvalSite else { return [] }
    var scopes: [WithScope] = []
    for (depth, scope) in site.scopes.enumerated() {
      if scope.isWith {
        scopes.append(.outer(depth: depth))
      } else if scope.bindings.contains(where: { $0.name == name }) {
        break
      }
    }
    return scopes
  }

  /// The caller's binding an identifier no scope of the tree declares
  /// names, if it has one.
  func outerBinding(ofIdentifier node: JSNodeID) -> OuterBinding? {
    guard let site = unit.directEvalSite, case .identifier(let nameID) = tree[node].kind else {
      return nil
    }
    let name = Array(tree.name(nameID).utf16)
    for (depth, scope) in site.scopes.enumerated() {
      if let binding = scope.bindings.first(where: { $0.name == name }) {
        return OuterBinding(depth: depth, binding: binding)
      }
    }
    return nil
  }

  /// A slot of the environment at `depth` of the site's scopes, from here:
  /// past every environment this code has opened and the ones its
  /// functions close over, back to the eval code's [[Environment]].
  mutating func outerAccess(depth: Int, slot: UInt16) -> SlotAccess {
    let beyond = outerScopes.count + depth
    if let innermost = openEnvironments.last {
      let hops = openEnvironments.count - 1 + beyond
      return SlotAccess(environment: innermost.register, hops: UInt16(hops), slot: slot)
    }
    usesClosureEnvironment = true
    return SlotAccess(environment: closureEnvironment, hops: UInt16(beyond), slot: slot)
  }

  /// GetValue of a caller's binding; a lexical one may be uninitialized.
  mutating func readOuter(_ outer: OuterBinding, into destination: Register) {
    let access = outerAccess(depth: outer.depth, slot: outer.binding.slot)
    emit(.getSlot(destination, access.environment, access.hops, access.slot))
    if outer.binding.kind != .variable {
      emit(.checkInitialized(destination, name(outer.binding.name)))
    }
  }

  /// PutValue to a caller's binding: SetMutableBinding, which checks a
  /// lexical binding is initialized and refuses an immutable one.
  mutating func writeOuter(_ outer: OuterBinding, from value: Register) {
    let access = outerAccess(depth: outer.depth, slot: outer.binding.slot)
    let bindingName = name(outer.binding.name)
    if outer.binding.kind == .lexical || outer.binding.kind == .constant {
      let mark = nextRegister
      let current = allocate()
      emit(.getSlot(current, access.environment, access.hops, access.slot))
      emit(.checkInitialized(current, bindingName))
      release(to: mark)
    }
    switch outer.binding.kind {
    case .variable, .lexical:
      emit(.setSlot(access.environment, access.hops, access.slot, value))
    case .constant: emit(.throwConstantAssignment(bindingName))
    case .functionName: if isStrict { emit(.throwConstantAssignment(bindingName)) }
    }
  }
}
