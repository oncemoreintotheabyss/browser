import JSLexer

/// What the parser knows about the class body it is inside.
struct JSParserClassState {
  /// How a private name has been declared so far.
  struct PrivateName {
    var isStatic: Bool
    var hasGetter = false
    var hasSetter = false

    /// Whether the name is only an accessor so far, so its other half may still be declared.
    var isAccessorOnly: Bool
  }

  /// A use of `#name` that the class has not declared yet.
  struct Reference {
    var name: JSNameID
    var offset: Int
  }

  var isDerived: Bool

  var hasConstructor = false

  var privateNames: [JSNameID: PrivateName] = [:]

  var references: [Reference] = []
}

/// Private names: each one a class declares must be unique, and each one used must be declared by
/// an enclosing class.
extension JSParser {
  /// `#name` as a class element's key.
  mutating func parsePrivateNameDeclaration() throws(JSSyntaxError) -> JSNodeID {
    guard case .privateIdentifier(let name) = token.kind else { throw unexpectedToken() }
    let start = startOffset
    if name.name == "constructor" {
      throw syntaxError("A class element cannot be named '#constructor'")
    }
    let nameID = intern(name.name)
    try advance()
    return makeNode(.privateName(name: nameID), from: start)
  }

  /// `#name` after `.` or `?.`.
  mutating func parsePrivateNameReference() throws(JSSyntaxError) -> JSNodeID {
    guard case .privateIdentifier(let name) = token.kind else { throw unexpectedToken() }
    let start = startOffset
    let nameID = intern(name.name)
    try advance()
    recordPrivateNameReference(nameID, at: start)
    return makeNode(.privateName(name: nameID), from: start)
  }

  /// Notes a use of `#name`. It is checked when the class body ends, since the declaration may
  /// come later; outside any class it is an error, reported at the end of the program, unless it
  /// is direct eval code inside a class that declares the name.
  mutating func recordPrivateNameReference(_ name: JSNameID, at offset: Int) {
    let reference = JSParserClassState.Reference(name: name, offset: offset)
    if classes.isEmpty {
      if let evalOptions, evalOptions.privateNames.contains(tree.name(name)) { return }
      module.undeclaredPrivateNames.append(reference)
    } else {
      classes[classes.count - 1].references.append(reference)
    }
  }

  /// Declares the private name `key` is, if it is one.
  ///
  /// - Throws: if the class has declared it already, other than as the other half of an accessor.
  mutating func declarePrivateName(
    _ key: JSPropertyKey, accessor: JSMethodModifiers.Accessor, isStatic: Bool
  ) throws(JSSyntaxError) {
    guard case .privateName(let name) = kind(of: key.node) else { return }
    let last = classes.count - 1
    var declared =
      classes[last].privateNames[name]
      ?? JSParserClassState.PrivateName(isStatic: isStatic, isAccessorOnly: accessor != .none)
    let isNew = classes[last].privateNames[name] == nil
    let isOtherHalf =
      declared.isAccessorOnly && declared.isStatic == isStatic
      && ((accessor == .getter && !declared.hasGetter)
        || (accessor == .setter && !declared.hasSetter))
    guard isNew || isOtherHalf else {
      throw syntaxError("Private name has already been declared", at: key.start)
    }
    if accessor == .getter { declared.hasGetter = true }
    if accessor == .setter { declared.hasSetter = true }
    classes[last].privateNames[name] = declared
  }

  /// Ends a class body: uses of private names it does not declare are left to the class around it.
  mutating func finishClassPrivateNames() throws(JSSyntaxError) {
    let state = classes.removeLast()
    for reference in state.references where state.privateNames[reference.name] == nil {
      recordPrivateNameReference(reference.name, at: reference.offset)
    }
  }

  /// - Throws: if a private name was used that no enclosing class declares.
  func checkPrivateNamesAreDeclared() throws(JSSyntaxError) {
    if let reference = module.undeclaredPrivateNames.first {
      throw syntaxError("Private name is not declared by an enclosing class", at: reference.offset)
    }
  }
}
