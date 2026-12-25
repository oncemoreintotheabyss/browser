import JSParser

/// Field initializers and static blocks, each a method of its own whose
/// scope the analysis opens at the element, and `super`.
extension FunctionCompiler {
  /// A field's initializer, as a method returning the value, closed over
  /// here. Returns the register holding it.
  ///
  /// An anonymous function under a computed key is named by the key
  /// (NamedEvaluation with the field's name): the initializer is named by
  /// the key when it is made, and names the function by its own name, which
  /// no script can reach.
  mutating func compileFieldInitializer(
    _ element: JSNodeID,
    _ value: JSNodeID,
    key: Register,
    _ flags: JSClassElementFlags
  ) throws(JSCompileError) -> Register {
    let fixedKey = flags.contains(.computed) ? nil : staticKey(tree[element].fieldKey)
    let namesByKey = fixedKey == nil && isAnonymousFunction(value)
    let initializer = try compileElementFunction(element) { compiler throws(JSCompileError) in
      let result = compiler.allocate()
      try compiler.compileValue(value, named: fixedKey, into: result)
      if namesByKey {
        let name = compiler.allocate()
        compiler.emit(.getProperty(name, Register(0), compiler.name(Array("name".utf16))))
        compiler.emit(.setFunctionName(result, name))
      }
      compiler.emit(.return(result))
    }
    if namesByKey { emit(.setFunctionName(initializer, key)) }
    return initializer
  }

  /// A static block, as a method.
  mutating func compileStaticBlock(_ element: JSNodeID) throws(JSCompileError) -> Register {
    guard case .staticBlock(let body) = tree[element].kind else { return allocate() }
    return try compileElementFunction(element) { compiler throws(JSCompileError) in
      try compiler.hoistFunctions(in: compiler.tree[body])
      try compiler.compileStatementList(Array(compiler.tree[body]))
      let result = compiler.allocate()
      compiler.emit(.loadUndefined(result))
      compiler.emit(.return(result))
    }
  }

  private mutating func compileElementFunction(
    _ element: JSNodeID,
    _ body: (inout FunctionCompiler) throws(JSCompileError) -> Void
  ) throws(JSCompileError) -> Register {
    guard let scope = analysis.scopes(openedBy: element).first else {
      throw error("A class element without a scope", at: element)
    }
    let parent = currentEnvironment()
    var compiler = FunctionCompiler(
      unit: unit, kind: .method, functionScope: scope, outerScopes: environmentChain(),
      isStrict: true)
    if analysis[scope].flags.contains(.usesThis) { compiler.code.flags.insert(.usesThis) }
    compiler.directEvalAllowances = [.newTarget, .superProperty]
    if case .propertyDefinition = tree[element].kind {
      compiler.directEvalAllowances.insert(.forbidsArguments)
    }
    compiler.closureEnvironment = compiler.allocate()
    compiler.emit(.nop)
    _ = compiler.enterScopes(openedBy: element)
    try body(&compiler)
    compiler.finishClosureEnvironment()
    code.functions.append(compiler.code)
    let closure = allocate()
    emit(.createClosure(closure, FunctionIndex(UInt32(code.functions.count - 1)), parent))
    return closure
  }

  /// Runs a static field's initializer or a static block with the
  /// constructor as `this`, and defines the field.
  mutating func runStatic(
    key: Register?,
    function: Register?,
    isPrivate: Bool,
    on constructor: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let value = allocate()
    if let function {
      emit(.setHomeObject(function, constructor))
      let first = allocate(2)
      emit(.move(first, function))
      emit(.move(first.advanced(by: 1), constructor))
      emit(.call(value, first, 0))
    } else {
      emit(.loadUndefined(value))
    }
    if let key {
      emit(
        isPrivate
          ? .addPrivateElement(constructor, key, value)
          : .defineIndexedField(constructor, key, value))
    }
    release(to: mark)
  }

  /// The binding a class's own name makes inside the class.
  func innerNameBinding(of node: JSNodeID) -> JSBindingID? {
    for scope in analysis.scopes(openedBy: node) {
      if let binding = analysis[scope].bindings.first(where: { analysis[$0].kind == .className }) {
        return binding
      }
    }
    return nil
  }

  /// `this`: in a derived constructor it is in its temporal dead zone until
  /// `super()` returns.
  mutating func compileThis(into destination: Register) {
    emit(.move(destination, .this))
    if isDerivedConstructor { emit(.checkInitialized(destination, name(Array("this".utf16)))) }
  }

  /// Whether an arrow function or direct eval code inside the function uses
  /// `this`: in a derived constructor they share its binding (the
  /// specification's GetThisEnvironment), which the interpreter keeps in a
  /// cell. `this` marks every arrow function it is in, so the arrows
  /// directly inside are enough to look at.
  func innerCodeUsesThis() -> Bool {
    if analysis[functionScope].flags.contains(.directEval) { return true }
    return analysis.scopes.contains { scope in
      guard scope.flags.contains(.arrow), scope.flags.contains(.usesThis),
        let parent = scope.parent
      else { return false }
      return analysis[parent].functionScope == functionScope
    }
  }

  /// `super.name` and `super[key]` (13.3.7).
  mutating func compileSuperProperty(
    _ property: JSNodeID,
    isComputed: Bool,
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let (base, key) = try evaluateSuperReference(property, isComputed: isComputed)
    emit(.getSuperProperty(destination, base, key))
    release(to: mark)
  }

  /// `delete super.name` and `delete super[key]`: the super reference is
  /// evaluated, and then deleting it is a ReferenceError (13.5.1.2).
  mutating func compileSuperDelete(_ property: JSNodeID, isComputed: Bool)
    throws(JSCompileError)
  {
    let mark = nextRegister
    _ = try evaluateSuperReference(property, isComputed: isComputed)
    let message = constant(.string(Array("Cannot delete a super property".utf16)))
    emit(.throwReferenceError(message))
    release(to: mark)
  }

  /// The steps of SuperProperty's evaluation in their order: GetThisBinding,
  /// the key's expression, then GetSuperBase (in MakeSuperPropertyReference).
  /// The key is converted later, by GetValue or PutValue.
  mutating func evaluateSuperReference(_ property: JSNodeID, isComputed: Bool)
    throws(JSCompileError) -> (base: Register, key: Register)
  {
    if isDerivedConstructor { emit(.checkInitialized(.this, name(Array("this".utf16)))) }
    let base = allocate()
    let key = allocate()
    if !isComputed, let fixedKey = staticKey(property) {
      loadString(fixedKey, into: key)
    } else {
      try compileExpression(property, into: key)
    }
    emit(.getSuperBase(base))
    return (base, key)
  }
}

extension JSNode {
  /// The key of a `propertyDefinition`.
  var fieldKey: JSNodeID {
    if case .propertyDefinition(let key, _, _) = kind { return key }
    return JSNodeID(index: 0)
  }
}
