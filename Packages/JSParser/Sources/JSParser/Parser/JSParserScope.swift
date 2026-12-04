/// The names one scope declares, kept only to find redeclarations (the early errors over
/// VarDeclaredNames and LexicallyDeclaredNames).
struct JSParserScope {
  enum Kind {
    /// A block, a `switch` case block, the head of a `for` statement, or a `catch` clause.
    case block

    /// A function body, a class static block, or the top of a Script: `var` stops here, and function
    /// declarations directly in it behave like `var`.
    case function

    /// The top of a Module: `var` stops here, and function declarations are lexical.
    case module
  }

  var kind: Kind

  /// `let`, `const`, `class`, imports, and whatever else may not be declared twice.
  var lexicalNames: Set<JSNameID> = []

  /// `var` names declared in this scope or in a block inside it.
  var variableNames: Set<JSNameID> = []

  /// Function declarations that may repeat: directly in a function, or in sloppy mode in a block.
  var functionNames: Set<JSNameID> = []

  /// The parameter of a `catch (name)` clause, which a `var` in its block may redeclare.
  var simpleCatchParameter: JSNameID?

  var isVariableScope: Bool { kind != .block }

  var treatsFunctionsAsVariables: Bool { kind == .function }
}

/// How a name is being declared.
enum JSParserBindingKind {
  /// A function declaration that Annex B lets repeat: sloppy mode, not async, not a generator.
  case function

  /// `let`, `const`, `class`, `using`, an import, or a function declaration that may not repeat.
  case lexical

  /// The parameter of `catch (name)`.
  case simpleCatchParameter

  /// `var`, a parameter, or a function declaration at the top of a function or Script.
  case variable
}

/// A label in scope, for `break` and `continue`.
struct JSParserLabel {
  var name: JSNameID

  /// Whether the label is on a loop, so `continue` may name it.
  var isLoop: Bool

  /// Where the statement the label is on starts.
  var statementStart: Int
}

extension JSParser {
  mutating func pushScope(_ kind: JSParserScope.Kind) {
    scopes.append(JSParserScope(kind: kind))
  }

  mutating func popScope() {
    scopes.removeLast()
  }

  /// Declares `name` in the current scope.
  ///
  /// - Throws: if the declaration conflicts with one already made.
  mutating func declare(
    _ name: JSNameID, as bindingKind: JSParserBindingKind, at offset: Int
  ) throws(JSSyntaxError) {
    let isRedeclared: Bool
    switch bindingKind {
    case .function: isRedeclared = declareFunction(name)
    case .lexical: isRedeclared = declareLexical(name)
    case .simpleCatchParameter: isRedeclared = declareSimpleCatchParameter(name)
    case .variable: isRedeclared = declareVariable(name)
    }
    if isRedeclared {
      throw syntaxError("Identifier has already been declared", at: offset)
    }
  }

  private mutating func declareLexical(_ name: JSNameID) -> Bool {
    let last = scopes.count - 1
    let scope = scopes[last]
    let isRedeclared =
      scope.lexicalNames.contains(name) || scope.functionNames.contains(name)
      || scope.variableNames.contains(name)
    scopes[last].lexicalNames.insert(name)
    return isRedeclared
  }

  private mutating func declareSimpleCatchParameter(_ name: JSNameID) -> Bool {
    let last = scopes.count - 1
    scopes[last].simpleCatchParameter = name
    return !scopes[last].lexicalNames.insert(name).inserted
  }

  private mutating func declareFunction(_ name: JSNameID) -> Bool {
    let last = scopes.count - 1
    let scope = scopes[last]
    var isRedeclared = scope.lexicalNames.contains(name)
    if !scope.treatsFunctionsAsVariables {
      isRedeclared = isRedeclared || scope.variableNames.contains(name)
    }
    scopes[last].functionNames.insert(name)
    return isRedeclared
  }

  /// A `var` is declared in every scope up to the function's, and conflicts with any of them.
  private mutating func declareVariable(_ name: JSNameID) -> Bool {
    var isRedeclared = false
    for index in scopes.indices.reversed() {
      let scope = scopes[index]
      if scope.lexicalNames.contains(name), scope.simpleCatchParameter != name {
        isRedeclared = true
      }
      if !scope.treatsFunctionsAsVariables, scope.functionNames.contains(name) {
        isRedeclared = true
      }
      scopes[index].variableNames.insert(name)
      if scope.isVariableScope { break }
    }
    return isRedeclared
  }

  /// Whether `name` is the parameter of an enclosing `catch (name)` clause of the current function.
  func isSimpleCatchParameterInScope(_ name: JSNameID) -> Bool {
    for scope in scopes.reversed() {
      if scope.simpleCatchParameter == name { return true }
      if scope.isVariableScope { break }
    }
    return false
  }
}
