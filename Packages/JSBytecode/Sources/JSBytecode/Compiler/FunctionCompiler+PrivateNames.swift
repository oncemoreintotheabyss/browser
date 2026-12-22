import JSParser

/// Private names (ECMA-262 section 6.2.12): each is a binding of its class's
/// scope whose value is a new Private Name every time the class is
/// evaluated, so it is read like any other binding.
extension FunctionCompiler {
  /// Gives each private name the class declares a new Private Name (step 6
  /// of ClassDefinitionEvaluation).
  mutating func createPrivateNames(of node: JSNodeID) throws(JSCompileError) {
    for scope in analysis.scopes(openedBy: node) {
      for binding in analysis[scope].bindings where analysis[binding].kind == .privateName {
        let mark = nextRegister
        let privateName = allocate()
        let description = Array(("#" + tree.name(analysis[binding].name)).utf16)
        emit(.newPrivateName(privateName, constant(.string(description))))
        try writeBinding(binding, from: privateName, mode: .initialize, at: node)
        release(to: mark)
      }
    }
  }

  /// Private methods and accessors: each function is kept in its Private
  /// Name. A static one's name is added to the constructor at once; an
  /// instance one's goes first into the [[Fields]] array (with no
  /// initializer), so InitializeInstanceElements adds the methods before
  /// any field. Returns the array, if one was needed.
  mutating func compilePrivateMethods(_ body: JSNodeList, _ first: Register)
    throws(JSCompileError) -> Register?
  {
    var fields: Register?
    var added: Set<JSBindingID> = []
    for element in tree[body] {
      guard case .methodDefinition(let key, let value, let kind, let flags) = tree[element].kind,
        Self.isPrivateName(tree[key].kind)
      else { continue }
      let isStatic = flags.contains(.isStatic)
      try compileClassMethod(key, value, kind, flags, on: isStatic ? first : first.advanced(by: 1))
      guard let binding = analysis.binding(declaredBy: key), added.insert(binding).inserted
      else { continue }
      let array = isStatic ? nil : fieldsArray(&fields)
      let mark = nextRegister
      let privateName = allocate()
      try compilePrivateName(key, into: privateName)
      if let array {
        let initializer = allocate()
        emit(.loadUndefined(initializer))
        emit(.appendElement(array, privateName))
        emit(.appendElement(array, initializer))
      } else {
        emit(.addPrivateElement(first, privateName, privateName))
      }
      release(to: mark)
    }
    return fields
  }

  /// Reads the Private Name a `privateName` node names: a use (`a.#x`,
  /// `#x in a`) or a class element's key. In direct eval code, a name no
  /// class of the tree declares is one of its caller's classes'.
  mutating func compilePrivateName(_ node: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    if let binding = analysis.reference(at: node)?.binding ?? analysis.binding(declaredBy: node) {
      try readBinding(binding, into: destination, checked: false, at: node)
      return
    }
    guard let outer = outerBinding(ofPrivateName: node) else {
      throw error("A private name no class declares", at: node)
    }
    readOuter(outer, into: destination)
  }

  /// `object.#x`, with the object already evaluated.
  mutating func compilePrivateMember(
    _ property: JSNodeID,
    of object: Register,
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let privateName = allocate()
    try compilePrivateName(property, into: privateName)
    emit(.getPrivate(destination, object, privateName))
    release(to: mark)
  }

  /// `#x in object` (13.10.1).
  mutating func compilePrivateIn(
    _ left: JSNodeID,
    _ right: JSNodeID,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    let mark = nextRegister
    let object = try compileOperand(right)
    let privateName = allocate()
    try compilePrivateName(left, into: privateName)
    noteLocation(of: node)
    emit(.hasPrivate(destination, privateName, object))
    release(to: mark)
  }

  static func isPrivateName(_ kind: JSNodeKind) -> Bool {
    if case .privateName = kind { return true }
    return false
  }
}
