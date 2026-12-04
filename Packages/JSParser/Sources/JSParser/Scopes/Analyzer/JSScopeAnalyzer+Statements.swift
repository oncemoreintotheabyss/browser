extension JSScopeAnalyzer {
  mutating func visitStatements(_ list: JSNodeList) {
    for nodeID in tree[list] {
      visit(nodeID)
    }
  }

  /// Visits a statement or declaration. Returns false if `nodeID` is not one.
  mutating func visitStatement(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .blockStatement(let body): visitBlock(nodeID, body: body)
    case .breakStatement, .continueStatement, .debuggerStatement, .emptyStatement: break
    case .doWhileStatement(let body, let test): visit(body, test)
    case .expressionStatement(let expression, _): visit(expression)
    case .forInStatement(let left, let right, let body): visitForInOrOf(nodeID, left, right, body)
    case .forOfStatement(let left, let right, let body, _):
      visitForInOrOf(nodeID, left, right, body)
    case .forStatement(let initializer, let test, let update, let body):
      visitFor(nodeID, initializer: initializer, test: test, update: update, body: body)
    case .ifStatement(let test, let consequent, let alternate):
      visit(test)
      visitIfClause(consequent)
      if let alternate { visitIfClause(alternate) }
    case .labeledStatement(_, let body): visitLabeledBody(body)
    case .returnStatement(let argument): visit(argument)
    case .switchStatement(let discriminant, let cases): visitSwitch(nodeID, discriminant, cases)
    case .throwStatement(let argument): visit(argument)
    case .tryStatement(let block, let handler, let finalizer): visit(block, handler, finalizer)
    case .catchClause(let parameter, let body): visitCatch(nodeID, parameter: parameter, body: body)
    case .whileStatement(let test, let body): visit(test, body)
    case .withStatement(let object, let body): visitWith(nodeID, object: object, body: body)
    case .variableDeclaration(let kind, let declarations):
      visitVariableDeclaration(kind: kind, declarations: declarations, isLoopHead: false)
    default: return false
    }
    return true
  }

  mutating func visitBlock(_ nodeID: JSNodeID, body: JSNodeList) {
    let outer = openScope(.block, node: nodeID)
    visitStatements(body)
    closeScope(returningTo: outer)
  }

  /// The body of an `if` or `else`. A function declaration there is treated as if it were in a
  /// block of its own (Annex B.3.3).
  private mutating func visitIfClause(_ nodeID: JSNodeID) {
    guard case .functionDeclaration(let function) = tree[nodeID].kind else {
      visit(nodeID)
      return
    }
    let outer = openScope(.block, node: nodeID)
    visitFunctionDeclaration(nodeID, function, isDirectlyInStatementList: true)
    closeScope(returningTo: outer)
  }

  /// A labelled function declaration is not directly in its statement list, so Annex B.3.2 does not
  /// hoist it.
  private mutating func visitLabeledBody(_ nodeID: JSNodeID) {
    if case .functionDeclaration(let function) = tree[nodeID].kind {
      visitFunctionDeclaration(nodeID, function, isDirectlyInStatementList: false)
    } else {
      visit(nodeID)
    }
  }

  private mutating func visitSwitch(
    _ nodeID: JSNodeID, _ discriminant: JSNodeID, _ cases: JSNodeList
  ) {
    visit(discriminant)
    let outer = openScope(.block, node: nodeID)
    for caseID in tree[cases] {
      guard case .switchCase(let test, let consequent) = tree[caseID].kind else { continue }
      visit(test)
      visitStatements(consequent)
    }
    closeScope(returningTo: outer)
  }

  private mutating func visitCatch(_ nodeID: JSNodeID, parameter: JSNodeID?, body: JSNodeID) {
    let outer = openScope(.catchClause, node: nodeID)
    if let parameter {
      bindPattern(parameter, as: .catchParameter, in: currentScope)
    }
    visit(body)
    closeScope(returningTo: outer)
  }

  private mutating func visitWith(_ nodeID: JSNodeID, object: JSNodeID, body: JSNodeID) {
    visit(object)
    let outer = openScope(.with, node: nodeID)
    visit(body)
    closeScope(returningTo: outer)
  }

  private mutating func visitFor(
    _ nodeID: JSNodeID, initializer: JSNodeID?, test: JSNodeID?, update: JSNodeID?, body: JSNodeID
  ) {
    let outer = currentScope
    if let initializer, isLexicalDeclaration(initializer) {
      _ = openScope(.block, node: nodeID)
    }
    visit(initializer, test, update)
    visit(body)
    closeScope(returningTo: outer)
  }

  /// A `for-in` or `for-of`. The expression after `in` or `of` is in the scope of the head's
  /// lexical declaration, where the names are in their temporal dead zone.
  private mutating func visitForInOrOf(
    _ nodeID: JSNodeID, _ left: JSNodeID, _ right: JSNodeID, _ body: JSNodeID
  ) {
    let outer = currentScope
    if isLexicalDeclaration(left) {
      _ = openScope(.block, node: nodeID)
    }
    if case .variableDeclaration(let kind, let declarations) = tree[left].kind {
      visitVariableDeclaration(kind: kind, declarations: declarations, isLoopHead: true)
    } else {
      visitAssignmentTarget(left, access: .write)
    }
    visit(right)
    visit(body)
    closeScope(returningTo: outer)
  }

  private func isLexicalDeclaration(_ nodeID: JSNodeID) -> Bool {
    guard case .variableDeclaration(let kind, _) = tree[nodeID].kind else { return false }
    return kind.isLexical
  }

  /// `var` names go to the variable scope, and each is also assigned by name when it has an
  /// initializer or heads a `for-in` or `for-of`. Lexical names go to the current scope.
  mutating func visitVariableDeclaration(
    kind: JSVariableKind, declarations: JSNodeList, isLoopHead: Bool
  ) {
    for declaratorID in tree[declarations] {
      guard case .variableDeclarator(let target, let initializer) = tree[declaratorID].kind else {
        continue
      }
      if kind == .var {
        let isAssigned = initializer != nil || isLoopHead
        bindPattern(target, as: .var, in: variableScope, isAssigned: isAssigned)
      } else {
        bindPattern(target, as: Self.bindingKind(of: kind), in: currentScope)
      }
      visit(initializer)
    }
  }

  private static func bindingKind(of kind: JSVariableKind) -> JSBindingKind {
    switch kind {
    case .awaitUsing: .awaitUsing
    case .const: .const
    case .let: .let
    case .using: .using
    case .var: .var
    }
  }
}
