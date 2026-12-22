import JSBytecode
import JSHeap

extension JSRuntime {
  /// GlobalDeclarationInstantiation ( script, env ): checks that the
  /// script's top-level names do not clash with what earlier scripts
  /// declared, then creates its `var` and lexical bindings. Functions are
  /// made and bound by the instructions after this one. For indirect eval
  /// code, the same steps of EvalDeclarationInstantiation with the global
  /// environment as varEnv: only `var` and function names, made deletable.
  ///
  /// ECMA-262 section 16.1.7: <https://tc39.es/ecma262/#sec-globaldeclarationinstantiation>
  /// ECMA-262 section 19.2.1.3: <https://tc39.es/ecma262/#sec-evaldeclarationinstantiation>
  mutating func declareGlobals(_ state: ExecutionState) throws(JSThrow) {
    let declarations = codes[state.codeID].block.globals
    let index = realmIndex(state)
    let global = realms[index].globalObject
    for lexical in declarations.lexicals {
      let key = key(lexical.name, state)
      let realm = realms[index]
      // HasLexicalDeclaration, then HasRestrictedGlobalProperty: a Script's
      // `var` and function bindings are non-configurable, so they clash; a
      // sloppy eval's are deletable and do not.
      if heap.getOwnProperty(realm.lexicals, key) != nil
        || heap.getOwnProperty(global, key)?.configurable == false
      {
        throw makeError(
          .syntaxError, "Identifier '\(nameText(lexical.name, state))' has already been declared")
      }
    }
    for name in declarations.functions + declarations.variables
    where heap.getOwnProperty(realms[index].lexicals, key(name, state)) != nil {
      throw makeError(
        .syntaxError, "Identifier '\(nameText(name, state))' has already been declared")
    }
    try checkFunctionsCanBeDeclared(declarations.functions, global, state)
    for name in declarations.variables {
      let key = key(name, state)
      if heap.getOwnProperty(global, key) == nil, !heap.isExtensible(global) {
        throw makeError(.typeError, "Cannot define global variable '\(nameText(name, state))'")
      }
    }
    for lexical in declarations.lexicals {
      let key = key(lexical.name, state)
      let binding = PropertyDescriptor.data(
        .empty, writable: !lexical.isConstant, enumerable: false, configurable: true)
      _ = try? heap.defineOwnProperty(realms[index].lexicals, key, binding)
    }
    // A new lexical binding may shadow a global property a cache points at.
    if !declarations.lexicals.isEmpty {
      for position in caches.indices { caches[position] = nil }
    }
    for name in declarations.variables {
      let key = key(name, state)
      if heap.getOwnProperty(global, key) == nil {
        // Eval code's are deletable: CreateGlobalVarBinding with D true.
        let binding = PropertyDescriptor.data(
          .undefined, writable: true, enumerable: true, configurable: declarations.isEval)
        _ = try? heap.defineOwnProperty(global, key, binding)
      }
    }
  }

  /// CanDeclareGlobalFunction for each function.
  private mutating func checkFunctionsCanBeDeclared(
    _ functions: [NameIndex],
    _ global: JSObject,
    _ state: ExecutionState
  ) throws(JSThrow) {
    for name in functions {
      let key = key(name, state)
      guard let existing = heap.getOwnProperty(global, key) else {
        if heap.isExtensible(global) { continue }
        throw makeError(.typeError, "Cannot declare global function '\(nameText(name, state))'")
      }
      if existing.configurable == true { continue }
      if existing.isDataDescriptor, existing.writable == true, existing.enumerable == true {
        continue
      }
      throw makeError(.typeError, "Cannot redefine global function '\(nameText(name, state))'")
    }
  }
}
