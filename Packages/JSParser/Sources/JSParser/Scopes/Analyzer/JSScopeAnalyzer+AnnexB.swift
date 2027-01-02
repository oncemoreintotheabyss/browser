/// Annex B.3.2: in sloppy mode code, a function declared directly in a block is also bound with
/// `var` in the enclosing function or Script, if replacing the declaration with `var` of the same
/// name would be no early error and the name is not a parameter. A function declared more than once
/// in its block is bound too, as engines do, though the letter of B.3.2 rules it out. In a
/// function, a block function named `arguments` is not bound with `var` (B.3.2.1).
extension JSScopeAnalyzer {
  mutating func applyAnnexBFunctionHoisting() {
    for candidate in annexBCandidates {
      let name = self[candidate.binding].name
      guard let variableScope = annexBVariableScope(for: name, outside: candidate.block) else {
        continue
      }
      if name == argumentsName, [.function, .functionBody].contains(self[variableScope].kind) {
        continue
      }
      if let existing = binding(named: name, in: variableScope) {
        let kind = self[existing].kind
        guard !kind.isLexical, kind != .parameter else { continue }
        self[candidate.binding].annexBVariable = existing
        continue
      }
      if isParameter(name, of: variableScope) { continue }
      let variable = declare(name, as: .var, in: variableScope, node: nil)
      self[candidate.binding].annexBVariable = variable
    }
  }

  /// The scope a `var` of `name` in `block` would belong to, or nil if a scope between them declares
  /// `name` in a way such a `var` would conflict with. The block itself is skipped: only other
  /// declarations of the same function can share its name there.
  private func annexBVariableScope(for name: JSNameID, outside block: JSScopeID) -> JSScopeID? {
    guard var scopeID = self[block].parent else { return nil }
    while true {
      let scope = self[scopeID]
      if scope.kind.isFunctionBoundary || scope.kind == .functionBody { return scopeID }
      if let existing = binding(named: name, in: scopeID), conflictsWithVariable(existing) {
        return nil
      }
      guard let parent = scope.parent else { return scopeID }
      scopeID = parent
    }
  }

  /// Whether a `var` of the same name, in a block inside the binding's scope, is an early error. It
  /// is for every block-level declaration but a `catch (name)` parameter (Annex B.3.4).
  private func conflictsWithVariable(_ bindingID: JSBindingID) -> Bool {
    let binding = self[bindingID]
    guard binding.kind == .catchParameter else { return true }
    guard case .catchClause(let parameter?, _) = tree[self[binding.scope].node].kind else {
      return true
    }
    guard case .identifier = tree[parameter].kind else { return true }
    return false
  }

  /// Whether `name` is a parameter of the function whose body is `functionBody`.
  private func isParameter(_ name: JSNameID, of variableScope: JSScopeID) -> Bool {
    guard self[variableScope].kind == .functionBody, let parent = self[variableScope].parent,
      let parameter = binding(named: name, in: parent)
    else { return false }
    return self[parameter].kind == .parameter
  }
}
