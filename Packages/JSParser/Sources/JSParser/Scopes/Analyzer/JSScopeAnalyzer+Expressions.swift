extension JSScopeAnalyzer {
  /// Visits each node that is present.
  mutating func visit(_ nodeIDs: JSNodeID?...) {
    for nodeID in nodeIDs {
      guard let nodeID else { continue }
      if visitStatement(nodeID) { continue }
      if visitExpression(nodeID) { continue }
      if visitFunctionOrClass(nodeID) { continue }
      if visitModuleItem(nodeID) { continue }
      visitLeaf(nodeID)
    }
  }

  mutating func visit(_ list: JSNodeList) {
    for nodeID in tree[list] {
      visit(nodeID)
    }
  }

  /// Visits an expression. Returns false if `nodeID` is not one, or is a function, class, or leaf.
  private mutating func visitExpression(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .arrayExpression(let elements): visit(elements)
    case .assignmentExpression(let `operator`, let left, let right):
      visitAssignmentTarget(left, access: `operator` == .assign ? .write : .readWrite)
      visit(right)
    case .awaitExpression(let argument): visit(argument)
    case .binaryExpression(_, let left, let right): visit(left, right)
    case .callExpression(let callee, let arguments, let isOptional):
      visitCall(callee: callee, arguments: arguments, isOptional: isOptional)
    case .chainExpression(let expression): visit(expression)
    case .conditionalExpression(let test, let consequent, let alternate):
      visit(test, consequent, alternate)
    case .identifier: reference(nodeID, access: .read)
    case .importExpression(let source, let options, _): visit(source, options)
    case .logicalExpression(_, let left, let right): visit(left, right)
    case .memberExpression(let object, let property, let isComputed, _):
      visitMember(object: object, property: property, isComputed: isComputed)
    case .newExpression(let callee, let arguments):
      visit(callee)
      visit(arguments)
    case .objectExpression(let properties): visit(properties)
    case .parenthesizedExpression(let expression): visit(expression)
    case .privateName: reference(nodeID, access: .read)
    case .property(let key, let value, _, let flags):
      if flags.contains(.computed) { visit(key) }
      visit(value)
    case .sequenceExpression(let expressions): visit(expressions)
    case .spreadElement(let argument): visit(argument)
    case .taggedTemplateExpression(let tag, let quasi): visit(tag, quasi)
    case .templateLiteral(_, let expressions): visit(expressions)
    case .unaryExpression(_, let argument): visit(argument)
    case .updateExpression(_, let argument, _): visitAssignmentTarget(argument, access: .readWrite)
    case .yieldExpression(let argument, _): visit(argument)
    default: return false
    }
    return true
  }

  /// Nodes with no children to visit. `this`, `super`, and `new.target` mark the function they
  /// belong to.
  private mutating func visitLeaf(_ nodeID: JSNodeID) {
    switch tree[nodeID].kind {
    case .metaProperty(.newTarget): markFunctionUses(.usesNewTarget)
    case .thisExpression: markFunctionUses(.usesThis)
    default: break
    }
  }

  private mutating func visitMember(object: JSNodeID, property: JSNodeID, isComputed: Bool) {
    if case .superExpression = tree[object].kind {
      markFunctionUses([.usesSuperProperty, .usesThis])
    } else {
      visit(object)
    }
    if isComputed {
      visit(property)
    } else if case .privateName = tree[property].kind {
      reference(property, access: .read)
    }
  }

  /// A call. `eval(...)` is a direct eval candidate (PerformEval): if `eval` turns out to be the
  /// intrinsic at run time, the code it evaluates sees the caller's scope.
  private mutating func visitCall(callee: JSNodeID, arguments: JSNodeList, isOptional: Bool) {
    if case .superExpression = tree[callee].kind {
      markFunctionUses([.usesSuperCall, .usesThis, .usesNewTarget])
    } else {
      visit(callee)
      if !isOptional, isEvalReference(callee) { markDirectEval() }
    }
    visit(arguments)
  }

  /// Whether `nodeID` evaluates to a Reference named `eval` that is not a property: `eval` itself,
  /// or `eval` in parentheses, which keep the Reference. `(0, eval)` and `eval?.()` do not.
  private func isEvalReference(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .identifier(let name): tree.name(name) == "eval"
    case .parenthesizedExpression(let expression): isEvalReference(expression)
    default: false
    }
  }

  private mutating func markDirectEval() {
    directEvalScopes.append(currentScope)
    markFunctionUses([.directEval, .usesThis, .usesNewTarget, .usesSuperProperty])
    if !isStrict {
      self[variableScope].flags.insert(.sloppyDirectEval)
    }
  }

  /// The target of an assignment, an update, or a `for-in` or `for-of` head that declares nothing:
  /// an identifier, a member expression, or a pattern made of them.
  mutating func visitAssignmentTarget(_ nodeID: JSNodeID, access: JSReferenceAccess) {
    switch tree[nodeID].kind {
    case .identifier: reference(nodeID, access: access)
    case .parenthesizedExpression(let expression): visitAssignmentTarget(expression, access: access)
    case .arrayPattern(let elements):
      for element in tree[elements] {
        visitAssignmentTarget(element, access: access)
      }
    case .objectPattern(let properties):
      for property in tree[properties] {
        visitAssignmentTarget(property, access: access)
      }
    case .property(let key, let value, _, let flags):
      if flags.contains(.computed) { visit(key) }
      visitAssignmentTarget(value, access: access)
    case .assignmentPattern(let left, let right):
      visitAssignmentTarget(left, access: access)
      visit(right)
    case .restElement(let argument): visitAssignmentTarget(argument, access: access)
    default: visit(nodeID)
    }
  }
}
