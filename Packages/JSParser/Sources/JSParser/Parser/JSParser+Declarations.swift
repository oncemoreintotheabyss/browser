import JSLexer

/// `var`, `let`, `const`, `using`, and `await using` declarations.
extension JSParser {
  /// A VariableStatement or a LexicalDeclaration. `token` is the declaration's keyword.
  mutating func parseVariableStatement(kind: JSVariableKind) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    if kind == .awaitUsing { try advance() }
    let mark = scratch.count
    repeat {
      scratch.append(try parseVariableDeclarator(kind: kind, isForHead: false))
    } while try eat(.comma)
    try consumeSemicolon()
    let declarations = finishList(from: mark)
    return makeNode(.variableDeclaration(kind: kind, declarations: declarations), from: start)
  }

  /// One binding of a declaration, with its initializer. The names it binds are declared.
  ///
  /// - Parameter isForHead: whether `in` or `of` may follow instead of an initializer.
  mutating func parseVariableDeclarator(
    kind: JSVariableKind, isForHead: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let isUsing = kind == .using || kind == .awaitUsing
    let target = isUsing ? try parseBindingIdentifier() : try parseBindingTarget()
    try declareBoundNames(
      of: target, as: kind == .var ? .variable : .lexical, forbidsLet: kind.isLexical)
    var initializer: JSNodeID?
    if try eat(.assign) {
      initializer = try parseAssignment()
    } else if !isForHead || !(isKeyword(.in) || isKeyword(.of)) {
      if kind == .const || isUsing {
        throw syntaxError("This declaration needs an initializer")
      }
      if identifierName(of: target) == nil {
        throw syntaxError("A destructuring declaration needs an initializer")
      }
    }
    return makeNode(.variableDeclarator(target: target, initializer: initializer), from: start)
  }

  /// Which declaration `using name` or `await using name` at `token` starts, if it starts one: the
  /// words and the name must be on one line.
  var usingDeclarationKind: JSVariableKind? {
    if isKeyword(.using) {
      guard let next = peekToken(), Self.continuesUsingDeclaration(next) else { return nil }
      return .using
    }
    guard isKeyword(.await), context.contains(.await), let (next, afterNext) = peekTwoTokens(),
      !next.isPrecededByLineTerminator, case .identifierName(let name) = next.kind,
      name.keyword == .using, !name.containsEscape, Self.continuesUsingDeclaration(afterNext)
    else { return nil }
    return .awaitUsing
  }

  /// The same in the head of a `for` statement, where `using of` is not a declaration.
  var usingDeclarationKindInForHead: JSVariableKind? {
    guard isKeyword(.using), let (next, afterNext) = peekTwoTokens(),
      case .identifierName(let name) = next.kind, name.keyword == .of, !name.containsEscape
    else { return usingDeclarationKind }
    return afterNext.kind == .punctuator(.assign) ? usingDeclarationKind : nil
  }

  private static func continuesUsingDeclaration(_ token: JSToken) -> Bool {
    guard !token.isPrecededByLineTerminator, case .identifierName(let name) = token.kind else {
      return false
    }
    return name.keyword?.reservation != .always
  }

  /// A `using` or `await using` declaration as a statement.
  mutating func parseUsingDeclaration(kind: JSVariableKind) throws(JSSyntaxError) -> JSNodeID {
    if !isModule, scopes.count == 1 {
      throw syntaxError("A using declaration is not allowed at the top of a script")
    }
    if scopes.count == switchCaseScopeDepth {
      throw syntaxError("A using declaration is not allowed directly in a switch case")
    }
    return try parseVariableStatement(kind: kind)
  }
}
