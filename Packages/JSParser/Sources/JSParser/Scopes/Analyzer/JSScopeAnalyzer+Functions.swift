extension JSScopeAnalyzer {
  /// Visits a function or class. Returns false if `nodeID` is neither.
  mutating func visitFunctionOrClass(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .arrowFunctionExpression(let function): visitFunction(nodeID, function, isArrow: true)
    case .classDeclaration(let parts): visitClass(nodeID, parts, isDeclaration: true)
    case .classExpression(let parts): visitClass(nodeID, parts, isDeclaration: false)
    case .functionDeclaration(let function):
      visitFunctionDeclaration(nodeID, function, isDirectlyInStatementList: true)
    case .functionExpression(let function):
      if let name = function.name {
        let outer = openScope(.functionName, node: nodeID)
        declare(name, as: .functionName, in: currentScope)
        visitFunction(nodeID, function, isArrow: false)
        closeScope(returningTo: outer)
      } else {
        visitFunction(nodeID, function, isArrow: false)
      }
    default: return false
    }
    return true
  }

  /// A function declaration binds its name like `var` at the top of a function or Script, and
  /// lexically in a block or at the top of a Module.
  mutating func visitFunctionDeclaration(
    _ nodeID: JSNodeID, _ function: JSFunction, isDirectlyInStatementList: Bool
  ) {
    if let name = function.name {
      let scope = self[currentScope]
      let isBlockLevel =
        scope.kind != .module && !scope.kind.isFunctionBoundary
        && scope.kind != .functionBody
      let bindingID = declare(name, as: .function, in: currentScope)
      let isPlain = !function.flags.contains(.async) && !function.flags.contains(.generator)
      if let bindingID, isBlockLevel, isPlain, isDirectlyInStatementList, !isStrict {
        annexBCandidates.append(JSAnnexBCandidate(binding: bindingID, block: currentScope))
      }
    }
    visitFunction(nodeID, function, isArrow: false)
  }

  /// The parameters and body of any function. The name, if any, has been declared.
  mutating func visitFunction(_ nodeID: JSNodeID, _ function: JSFunction, isArrow: Bool) {
    var flags: JSScopeFlags = function.flags.contains(.strict) ? .strict : []
    if isArrow { flags.insert(.arrow) }
    let hasParameterExpressions = tree[function.parameters].contains(where: containsExpression)
    if hasParameterExpressions { flags.insert(.parameterExpressions) }
    let outer = openScope(.function, node: nodeID, flags: flags)
    let functionScope = currentScope
    for parameter in tree[function.parameters] {
      bindPattern(parameter, as: .parameter, in: functionScope)
    }
    if function.flags.contains(.expressionBody) {
      visit(function.body)
    } else if case .blockStatement(let body) = tree[function.body].kind {
      if hasParameterExpressions {
        _ = openScope(.functionBody, node: function.body)
      }
      visitStatements(body)
    }
    closeScope(returningTo: outer)
    if !isArrow {
      declareArguments(in: functionScope)
    }
  }

  /// Declares the binding the arguments object initializes, unless a parameter, or (when the
  /// parameters contain no expressions) a function or lexical declaration of the body, is named
  /// `arguments` (FunctionDeclarationInstantiation, argumentsObjectNeeded).
  /// When the parameters contain expressions, the body's declarations are in a `functionBody` scope
  /// and cannot be found here, which is what the specification asks.
  private mutating func declareArguments(in functionScope: JSScopeID) {
    let hasDirectEval = self[functionScope].flags.contains(.directEval)
    guard let argumentsName = argumentsName ?? (hasDirectEval ? internedArgumentsName : nil) else {
      argumentsObjectScopes.append(functionScope)
      return
    }
    guard let existing = binding(named: argumentsName, in: functionScope) else {
      _ = declare(argumentsName, as: .arguments, in: functionScope, node: nil)
      argumentsObjectScopes.append(functionScope)
      return
    }
    if self[existing].kind == .var {
      self[existing].kind = .arguments
      argumentsObjectScopes.append(functionScope)
    }
  }

  /// Whether a parameter contains an expression: a default value or a computed key
  /// (ContainsExpression).
  func containsExpression(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .assignmentPattern: true
    case .arrayPattern(let elements): tree[elements].contains(where: containsExpression)
    case .objectPattern(let properties): tree[properties].contains(where: containsExpression)
    case .property(_, let value, _, let flags):
      flags.contains(.computed) || containsExpression(value)
    case .restElement(let argument): containsExpression(argument)
    default: false
    }
  }

  /// Declares the names a binding pattern binds, and visits its default values and computed keys.
  ///
  /// - Parameter isAssigned: whether each name is also assigned by name, as a `var` with an
  ///   initializer is.
  mutating func bindPattern(
    _ nodeID: JSNodeID, as kind: JSBindingKind, in scopeID: JSScopeID, isAssigned: Bool = false
  ) {
    switch tree[nodeID].kind {
    case .identifier:
      declare(nodeID, as: kind, in: scopeID)
      if isAssigned { reference(nodeID, access: .write) }
    case .arrayPattern(let elements):
      for element in tree[elements] {
        bindPattern(element, as: kind, in: scopeID, isAssigned: isAssigned)
      }
    case .objectPattern(let properties):
      for property in tree[properties] {
        bindPattern(property, as: kind, in: scopeID, isAssigned: isAssigned)
      }
    case .property(let key, let value, _, let flags):
      if flags.contains(.computed) { visit(key) }
      bindPattern(value, as: kind, in: scopeID, isAssigned: isAssigned)
    case .assignmentPattern(let left, let right):
      bindPattern(left, as: kind, in: scopeID, isAssigned: isAssigned)
      visit(right)
    case .restElement(let argument):
      bindPattern(argument, as: kind, in: scopeID, isAssigned: isAssigned)
    default: break
    }
  }
}
