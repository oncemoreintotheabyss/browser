import JSParser

/// Calls written `eval(...)`, which are direct evals when the callee turns
/// out to be %eval%. The scope analysis puts every binding such a call can
/// see in an environment slot, so its site lists them by name.
extension FunctionCompiler {
  /// Whether a call is a direct eval candidate: its callee is the name
  /// `eval`, maybe in parentheses, it is not `eval?.()`, and it has no
  /// spread argument (which runs as an ordinary call for now).
  ///
  /// ECMA-262 section 13.3.6.1: <https://tc39.es/ecma262/#sec-function-calls-runtime-semantics-evaluation>
  func isDirectEvalCall(callee: JSNodeID, isOptional: Bool, hasSpread: Bool) -> Bool {
    guard !isOptional, !hasSpread else { return false }
    var inner = callee
    while case .parenthesizedExpression(let expression) = tree[inner].kind { inner = expression }
    guard case .identifier(let nameID) = tree[inner].kind else { return false }
    return tree.name(nameID) == "eval"
  }

  /// Records what a direct eval at this point can see: the scopes of this
  /// tree, then, in direct eval code, its own caller's.
  mutating func directEvalSite() -> DirectEvalSiteIndex {
    let environment = currentEnvironment()
    let scopes =
      environmentChain().map { describeForDirectEval($0) } + (unit.directEvalSite?.scopes ?? [])
    code.directEvalSites.append(
      DirectEvalSite(
        isStrict: isStrict, environment: environment, scopes: scopes,
        declaresVariablesGlobally: declaresVariablesGlobally, allowances: directEvalAllowances))
    return DirectEvalSiteIndex(UInt16(code.directEvalSites.count - 1))
  }

  /// Whether this code's variable environment is the global environment: a
  /// Script's top level, sloppy indirect eval code's, or sloppy direct eval
  /// code's whose caller's is.
  var declaresVariablesGlobally: Bool {
    guard functionScope == analysis.rootScope, !isStrict else { return false }
    guard let site = unit.directEvalSite else { return true }
    return site.declaresVariablesGlobally
  }

  /// What a direct eval may contain in a function of the kind, not an arrow
  /// function.
  static func directEvalAllowances(of kind: FunctionKind, isDerived: Bool)
    -> DirectEvalAllowances
  {
    switch kind {
    case .classConstructor:
      isDerived ? [.newTarget, .superProperty, .superCall] : [.newTarget, .superProperty]
    case .getter, .method, .setter: [.newTarget, .superProperty]
    case .arrow, .generator, .normal: [.newTarget]
    case .script: []
    }
  }

  private func describeForDirectEval(_ scope: JSScopeID) -> DirectEvalScope {
    if analysis[scope].kind == .with { return DirectEvalScope(isWith: true, bindings: []) }
    var bindings: [DirectEvalBinding] = []
    for bindingID in analysis[scope].bindings {
      let binding = analysis[bindingID]
      guard case .slot(let slot) = unit.placement(of: bindingID),
        let kind = Self.directEvalKind(of: binding.kind)
      else { continue }
      bindings.append(
        DirectEvalBinding(name: Array(tree.name(binding.name).utf16), slot: slot, kind: kind))
    }
    return DirectEvalScope(
      isWith: false, bindings: bindings, evalVariablesSlot: unit.evalVariablesSlots[scope])
  }

  /// How eval code may use a binding of each kind. A parameter is checked:
  /// one of a list with defaults is in its temporal dead zone until its
  /// element runs. Private names are reached only through syntax eval code
  /// does not have yet.
  static func directEvalKind(of kind: JSBindingKind) -> DirectEvalBindingKind? {
    switch kind {
    case .arguments, .catchParameter, .function, .var: .variable
    case .class, .let, .parameter: .lexical
    case .awaitUsing, .className, .const, .import, .using: .constant
    case .functionName: .functionName
    case .privateName: nil
    }
  }
}
