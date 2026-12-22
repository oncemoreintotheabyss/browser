import JSBytecode
import JSHeap

/// `import()` and `import.meta`.
extension JSRuntime {
  mutating func executeModuleInstruction(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .importCall(let destination, let specifier, let options):
      let promise = importCall(
        value(specifier, state), value(options, state), isDeferred: false, state)
      set(destination, state, .object(promise))
    case .importDeferCall(let destination, let specifier, let options):
      let promise = importCall(
        value(specifier, state), value(options, state), isDeferred: true, state)
      set(destination, state, .object(promise))
    case .importSourceCall(let destination, let specifier):
      let promise = importSourceCall(value(specifier, state), state)
      set(destination, state, .object(promise))
    case .loadImportMeta(let destination):
      set(destination, state, try importMeta(state))
    default: try executeDisposal(instruction, &state)
    }
  }

  /// EvaluateImportCall's steps after its arguments: a promise of the
  /// module's namespace object (its deferred one for `import.defer()`),
  /// rejected with whatever goes wrong.
  ///
  /// ECMA-262 section 13.3.10.1.1: <https://tc39.es/ecma262/#sec-evaluate-import-call>
  private mutating func importCall(
    _ specifier: JSValue, _ options: JSValue, isDeferred: Bool, _ state: ExecutionState
  )
    -> JSObject
  {
    let promise = makePromise(prototype: realm(state)[.promisePrototype])
    // Evaluating the module runs script, where the collector may run.
    let root = heap.makePersistentRoot(.object(promise))
    defer { heap.releasePersistentRoot(root) }
    do {
      let specifierString = heap.repairedSwiftString(of: try toString(specifier))
      let attributes = try importAttributes(options)
      let request = ModuleRequest(
        specifier: specifierString, attributes: attributes, isDeferred: isDeferred)
      try continueDynamicImport(
        promise, request, referrer: codes[state.codeID].referrer, realm: state.realm)
    } catch {
      rejectPromise(promise, error.value)
    }
    return promise
  }

  /// The attributes of `import()`'s options: its `with` object's
  /// enumerable string-valued properties, sorted by key, each one the host
  /// supports.
  private mutating func importAttributes(_ options: JSValue) throws(JSThrow)
    -> [ModuleImportAttribute]
  {
    if options.isUndefined { return [] }
    guard let optionsObject = options.object else {
      throw makeError(.typeError, "The options of import() must be an object")
    }
    let with = try get(optionsObject, heap.propertyKey("with"), receiver: options)
    if with.isUndefined { return [] }
    guard let withObject = with.object else {
      throw makeError(.typeError, "The 'with' option of import() must be an object")
    }
    var attributes: [ModuleImportAttribute] = []
    for key in try ownPropertyKeys(withObject) where key.symbol == nil {
      guard try getOwnProperty(withObject, key)?.enumerable == true else { continue }
      let attribute = try get(withObject, key, receiver: with)
      guard let string = attribute.string else {
        throw makeError(.typeError, "An import attribute's value must be a string")
      }
      let name = heap.value(of: key).string.map { heap.repairedSwiftString(of: $0) } ?? ""
      attributes.append(
        ModuleImportAttribute(key: name, value: heap.repairedSwiftString(of: string)))
    }
    for attribute in attributes where attribute.key != "type" {
      throw makeError(.typeError, "The import attribute '\(attribute.key)' is not supported")
    }
    return attributes.sorted { $0.key.utf16.lexicographicallyPrecedes($1.key.utf16) }
  }

  /// HostLoadImportedModule and ContinueDynamicImport: loads the module
  /// and its graph at once, then links and evaluates it in a job, as the
  /// reaction to LoadRequestedModules' promise would, so a module importing
  /// one already loaded does not run it in the middle of its own body.
  ///
  /// ECMA-262 section 16.2.1.10: <https://tc39.es/ecma262/#sec-ContinueDynamicImport>
  private mutating func continueDynamicImport(
    _ promise: JSObject,
    _ request: ModuleRequest,
    referrer: String,
    realm: Int
  ) throws(JSThrow) {
    let (module, _) = try loadImportedModule(request, referrer: referrer, realm: realm)
    try loadRequestedModules(module)
    let record = makeObject(
      prototype: realms[realm].objectPrototype, slots: .dynamicImport,
      values: [
        .object(promise), .number(Double(module)), .boolean(request.isDeferred), .number(0),
      ])
    let loaded = makePromise(prototype: realms[realm][.promisePrototype])
    fulfillPromise(loaded, .undefined)
    let onLoaded = makeClosure(.dynamicImportLoaded, length: 0, data: .object(record))
    performPromiseThen(loaded, onFulfilled: .object(onLoaded), onRejected: .undefined)
  }

  /// The `import()` promise and the module number of a record.
  private func dynamicImport(_ data: JSValue) -> (JSObject, Int)? {
    guard let record = data.object, let values = heap.internalSlots(of: record)?.values,
      let promise = values[0].object, let module = values[1].number
    else { return nil }
    return (promise, Int(module))
  }

  /// ContinueDynamicImport's reaction to the loaded graph: links and
  /// evaluates the module, and settles the promise when its evaluation
  /// does.
  static func dynamicImportLoaded(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let (promise, module) = runtime.dynamicImport(call.data) else { return .undefined }
    do {
      try runtime.link(module)
    } catch {
      runtime.rejectPromise(promise, error.value)
      return .undefined
    }
    // `import.defer()` evaluates only the module's asynchronous
    // dependencies, all of them before it settles.
    var seen: Set<Int> = []
    let evaluated =
      runtime.isDeferredImport(call.data)
      ? runtime.asynchronousTransitiveDependencies(of: module, &seen) : [module]
    runtime.setPendingEvaluations(evaluated.count, of: call.data)
    if evaluated.isEmpty { return try dynamicImportFulfilled(&runtime, call) }
    for evaluatedModule in evaluated {
      let evaluation = runtime.evaluate(evaluatedModule)
      let onFulfilled = runtime.makeClosure(.dynamicImportFulfilled, length: 0, data: call.data)
      let onRejected = runtime.makeClosure(
        .dynamicImportRejected, length: 1, data: .object(promise))
      runtime.performPromiseThen(
        evaluation, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
    }
    return .undefined
  }

  /// ContinueDynamicImport's onFulfilled, once every evaluation it waits
  /// for has finished: resolves the promise with the namespace, which may
  /// be a thenable (a deferred namespace never is).
  static func dynamicImportFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let (promise, module) = runtime.dynamicImport(call.data) else { return .undefined }
    let pending = runtime.pendingEvaluations(of: call.data) - 1
    runtime.setPendingEvaluations(pending, of: call.data)
    if pending > 0 || runtime.promiseState(promise) != .pending { return .undefined }
    let namespace = runtime.moduleNamespace(module, isDeferred: runtime.isDeferredImport(call.data))
    try runtime.resolvePromise(promise, with: .object(namespace))
    return .undefined
  }

  /// ContinueDynamicImport's onRejected: rejects the promise with the
  /// evaluation's error, unless another evaluation already did.
  static func dynamicImportRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if let promise = call.data.object, runtime.promiseState(promise) == .pending {
      runtime.rejectPromise(promise, runtime.argument(call, 0))
    }
    return .undefined
  }

  /// Whether a record is of `import.defer()`.
  private func isDeferredImport(_ data: JSValue) -> Bool {
    data.object.flatMap { heap.internalSlots(of: $0)?.values[2].boolean } ?? false
  }

  /// How many evaluations a record still waits for.
  private func pendingEvaluations(of data: JSValue) -> Int {
    Int(data.object.flatMap { heap.internalSlots(of: $0)?.values[3].number } ?? 0)
  }

  private mutating func setPendingEvaluations(_ count: Int, of data: JSValue) {
    guard let record = data.object else { return }
    heap.withInternalSlots(of: record) { $0.values[3] = .number(Double(count)) }
  }

  /// `import.meta`: the running module's object, with no prototype, made
  /// the first time (HostGetImportMetaProperties adds nothing).
  ///
  /// ECMA-262 section 13.3.12.1: <https://tc39.es/ecma262/#sec-meta-properties-runtime-semantics-evaluation>
  private mutating func importMeta(_ state: ExecutionState) throws(JSThrow) -> JSValue {
    guard let module = moduleNumbers[codes[state.codeID].referrer] else {
      throw makeError(.syntaxError, "import.meta is only valid in a module")
    }
    if let meta = modules[module].importMeta { return .object(meta) }
    let meta = heap.makeObject(prototype: nil)
    _ = heap.makePersistentRoot(.object(meta))
    modules[module].importMeta = meta
    return .object(meta)
  }
}
