extension JSScopeAnalyzer {
  /// Resolves every reference to the nearest enclosing binding of its name, and marks the bindings
  /// it uses.
  mutating func resolveReferences() {
    for index in analysis.references.indices {
      let reference = analysis.references[index]
      switch tree[reference.node].kind {
      case .identifier(let name):
        let (bindingID, isDynamic) = resolve(name, from: reference.scope)
        analysis.references[index].binding = bindingID
        analysis.references[index].isDynamic = isDynamic
        guard let bindingID else { continue }
        self[bindingID].flags.formUnion(reference.access.bindingFlags)
        if self[reference.scope].functionScope != self[self[bindingID].scope].functionScope {
          self[bindingID].flags.insert(.captured)
        }
      case .privateName(let name):
        let bindingID = resolvePrivate(name, from: reference.scope)
        analysis.references[index].binding = bindingID
        if let bindingID { self[bindingID].flags.formUnion(reference.access.bindingFlags) }
      default:
        continue
      }
    }
  }

  /// The nearest binding of `name` from `scopeID` outward, and whether a `with` or a sloppy mode
  /// direct `eval` on the way may put a different binding in front of it at run time.
  private func resolve(_ name: JSNameID, from scopeID: JSScopeID) -> (JSBindingID?, Bool) {
    var isDynamic = false
    var current: JSScopeID? = scopeID
    while let scopeID = current {
      if let bindingID = binding(named: name, in: scopeID) {
        return (bindingID, isDynamic)
      }
      let scope = self[scopeID]
      if scope.kind == .with || scope.flags.contains(.sloppyDirectEval) {
        isDynamic = true
      }
      current = scope.parent
    }
    return (nil, isDynamic)
  }

  /// The private name `name` declared by `classScope` or a class it is inside.
  private func resolvePrivate(_ name: JSNameID, from classScope: JSScopeID) -> JSBindingID? {
    var current: JSScopeID? = classScope
    while let scopeID = current {
      if let bindingID = privateBindingsByName[scopeID]?[name] {
        return bindingID
      }
      current = self[scopeID].parent
    }
    return nil
  }

  /// Code a direct `eval` evaluates may use any name in scope where it is called, so every binding
  /// of that scope and the scopes around it is captured.
  mutating func markBindingsVisibleToDirectEval() {
    var visited: Set<JSScopeID> = []
    for evalScope in directEvalScopes {
      var current: JSScopeID? = evalScope
      while let scopeID = current, visited.insert(scopeID).inserted {
        for bindingID in self[scopeID].bindings {
          self[bindingID].flags.insert(.captured)
        }
        current = self[scopeID].parent
      }
    }
  }

  /// A function needs its arguments object if the binding it initializes is used, or a direct
  /// `eval` in it may use it.
  mutating func markArgumentsObjects() {
    for scopeID in argumentsObjectScopes {
      var isNeeded = self[scopeID].flags.contains(.directEval)
      if let argumentsName, let bindingID = binding(named: argumentsName, in: scopeID) {
        isNeeded = isNeeded || !self[bindingID].flags.isDisjoint(with: [.read, .captured])
      }
      if isNeeded { self[scopeID].flags.insert(.needsArgumentsObject) }
    }
  }
}
