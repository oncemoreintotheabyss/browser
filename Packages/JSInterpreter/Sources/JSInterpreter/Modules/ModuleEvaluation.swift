import JSHeap

/// Evaluation: a depth-first search over the linked module graph that runs
/// each module's body after its dependencies', and a module with top-level
/// `await`, or waiting for one, once they have finished.
///
/// ECMA-262 section 16.2.1.6.1.3: <https://tc39.es/ecma262/#sec-moduleevaluation>
extension JSRuntime {
  /// Evaluate ( ): the promise of the module's evaluation, made once.
  mutating func evaluate(_ start: Int) -> JSObject {
    var module = start
    if modules[module].status == .evaluatingAsync || modules[module].status == .evaluated {
      module = modules[module].cycleRoot ?? module
    }
    if let promise = modules[module].topLevelPromise { return promise }
    let promise = makePromise(prototype: realms[modules[module].realm][.promisePrototype])
    _ = heap.makePersistentRoot(.object(promise))
    modules[module].topLevelPromise = promise
    var stack: [Int] = []
    do {
      _ = try innerModuleEvaluation(module, &stack, 0)
      if modules[module].status == .evaluated { fulfillPromise(promise, .undefined) }
    } catch {
      _ = heap.makePersistentRoot(error.value)
      for evaluating in stack {
        modules[evaluating].status = .evaluated
        modules[evaluating].evaluationError = error.value
      }
      rejectPromise(promise, error.value)
    }
    return promise
  }

  /// InnerModuleEvaluation ( module, stack, index ).
  ///
  /// ECMA-262 section 16.2.1.6.1.3.1: <https://tc39.es/ecma262/#sec-innermoduleevaluation>
  private mutating func innerModuleEvaluation(_ module: Int, _ stack: inout [Int], _ start: Int)
    throws(JSThrow) -> Int
  {
    switch modules[module].status {
    case .evaluatingAsync, .evaluated:
      if let error = modules[module].evaluationError { throw JSThrow(error) }
      return start
    case .evaluating, .new, .unlinked, .linking: return start
    case .linked: break
    }
    modules[module].status = .evaluating
    modules[module].dfsIndex = start
    modules[module].dfsAncestorIndex = start
    modules[module].pendingAsyncDependencies = 0
    stack.append(module)
    let index = try evaluateRequestedModules(module, &stack, start + 1)
    if modules[module].pendingAsyncDependencies > 0
      || modules[module].declarations.hasTopLevelAwait
    {
      asyncEvaluationCount += 1
      modules[module].asyncEvaluationOrder = .order(asyncEvaluationCount)
      if modules[module].pendingAsyncDependencies == 0 { try executeAsyncModule(module) }
    } else {
      try executeModule(module)
    }
    if modules[module].dfsAncestorIndex == modules[module].dfsIndex {
      while let done = stack.popLast() {
        modules[done].status =
          modules[done].asyncEvaluationOrder == .unset ? .evaluated : .evaluatingAsync
        modules[done].cycleRoot = module
        if done == module { break }
      }
    }
    return index
  }

  /// InnerModuleEvaluation's loop over the modules this one requests (for
  /// a deferred request, the asynchronous modules its graph holds):
  /// evaluates each, and counts the async ones it must wait for.
  private mutating func evaluateRequestedModules(
    _ module: Int,
    _ stack: inout [Int],
    _ start: Int
  ) throws(JSThrow) -> Int {
    var index = start
    for requested in evaluationList(of: module) {
      index = try innerModuleEvaluation(requested, &stack, index)
      var required = requested
      if modules[required].status == .evaluating {
        modules[module].dfsAncestorIndex = min(
          modules[module].dfsAncestorIndex, modules[required].dfsAncestorIndex)
      } else {
        required = modules[required].cycleRoot ?? required
        if let error = modules[required].evaluationError { throw JSThrow(error) }
      }
      if case .order = modules[required].asyncEvaluationOrder {
        modules[module].pendingAsyncDependencies += 1
        modules[required].asyncParentModules.append(module)
      }
    }
    return index
  }

  /// ExecuteModule ( ) of a module without top-level `await`: its body
  /// runs to its end at once, and what it throws is thrown.
  ///
  /// ECMA-262 section 16.2.1.7.3.4: <https://tc39.es/ecma262/#sec-source-text-module-record-execute-module>
  mutating func executeModule(_ module: Int) throws(JSThrow) {
    let promise = try runModuleBody(module)
    guard promiseState(promise) == .rejected else { return }
    trackRejection(promise, .handle)
    heap.withInternalSlots(of: promise) { $0.values[PromiseSlot.isHandled] = .boolean(true) }
    throw JSThrow(heap.internalSlots(of: promise)?.values[PromiseSlot.result] ?? .undefined)
  }

  /// ExecuteAsyncModule ( module ): runs the body, and goes on with the
  /// modules waiting for it when its promise settles.
  ///
  /// ECMA-262 section 16.2.1.6.1.3.2: <https://tc39.es/ecma262/#sec-execute-async-module>
  mutating func executeAsyncModule(_ module: Int) throws(JSThrow) {
    let promise = try runModuleBody(module)
    let data = JSValue.number(Double(module))
    let onFulfilled = makeClosure(.moduleAsyncFulfilled, length: 0, data: data)
    let onRejected = makeClosure(.moduleAsyncRejected, length: 1, data: data)
    performPromiseThen(promise, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
  }

  /// Calls the module's code with its environment, and returns the promise
  /// its async body returns.
  private mutating func runModuleBody(_ module: Int) throws(JSThrow) -> JSObject {
    let record = modules[module]
    let slots = FunctionSlots(
      code: UInt32(record.codeID), realm: UInt32(record.realm),
      environment: .object(record.environment), flags: [.strict])
    let function = heap.makeFunction(slots, prototype: realms[record.realm].functionPrototype)
    let result = try callCode(
      slots, callee: .object(function), this: .undefined, arguments: [], newTarget: .undefined)
    guard let promise = result.object else { throw makeError(.typeError, "Not a promise") }
    return promise
  }
}
