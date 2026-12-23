extension JSScopeAnalyzer {
  /// A class. Its heritage and computed keys are evaluated in its scope, where its own name is in
  /// its temporal dead zone; the heritage sees only the enclosing class's private names
  /// (ClassDefinitionEvaluation).
  mutating func visitClass(_ nodeID: JSNodeID, _ parts: JSClass, isDeclaration: Bool) {
    if isDeclaration, let name = parts.name {
      declare(name, as: .class, in: currentScope)
    }
    visitDecorators(of: nodeID)
    let outer = openScope(.class, node: nodeID, flags: .strict)
    let classScope = currentScope
    if let name = parts.name, case .identifier(let nameID) = tree[name].kind {
      let bindingID = declare(nameID, as: .className, in: classScope, node: name)
      if !isDeclaration {
        analysis.bindingByNode[name] = bindingID
      }
    }
    visit(parts.superclass)
    let outerPrivateScope = privateScope
    privateScope = classScope
    declarePrivateNames(of: parts.body, in: classScope)
    for element in tree[parts.body] {
      visitDecorators(of: element)
      visitClassElement(element)
    }
    privateScope = outerPrivateScope
    closeScope(returningTo: outer)
  }

  /// A class's decorators are evaluated where the class is, its elements' decorators in its scope.
  private mutating func visitDecorators(of nodeID: JSNodeID) {
    for decorator in tree[tree.decorators(of: nodeID)] {
      visit(decorator)
    }
  }

  /// Declares the private names of a class's elements. A getter and setter pair is one binding.
  private mutating func declarePrivateNames(of body: JSNodeList, in classScope: JSScopeID) {
    var names: [JSNameID: JSBindingID] = [:]
    for element in tree[body] {
      let key: JSNodeID
      switch tree[element].kind {
      case .methodDefinition(let elementKey, _, _, _): key = elementKey
      case .propertyDefinition(let elementKey, _, _): key = elementKey
      default: continue
      }
      guard case .privateName(let name) = tree[key].kind else { continue }
      if let existing = names[name] {
        analysis.bindingByNode[key] = existing
        continue
      }
      let bindingID = JSBindingID(index: UInt32(analysis.bindings.count))
      analysis.bindings.append(
        JSBinding(name: name, kind: .privateName, scope: classScope, node: key))
      self[classScope].bindings.append(bindingID)
      analysis.bindingByNode[key] = bindingID
      names[name] = bindingID
    }
    privateBindingsByName[classScope] = names
  }

  /// A method's function is visited like any other. A field's initializer and a static block are
  /// each a function boundary of their own.
  private mutating func visitClassElement(_ nodeID: JSNodeID) {
    switch tree[nodeID].kind {
    case .methodDefinition(let key, let value, _, let flags):
      if flags.contains(.computed) { visit(key) }
      visit(value)
    case .propertyDefinition(let key, let value, let flags):
      if flags.contains(.computed) { visit(key) }
      guard let value else { return }
      let outer = openScope(.classField, node: nodeID)
      visit(value)
      closeScope(returningTo: outer)
    case .staticBlock(let body):
      let outer = openScope(.staticBlock, node: nodeID)
      visitStatements(body)
      closeScope(returningTo: outer)
    default:
      break
    }
  }
}
