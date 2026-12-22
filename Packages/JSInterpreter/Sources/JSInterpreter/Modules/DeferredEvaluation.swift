import JSHeap

/// Deferred import evaluation: a module imported with `import defer` is
/// linked with its importer but evaluated only when its deferred namespace
/// is first used, at once and synchronously; only its asynchronous
/// dependencies, which cannot run that way, are evaluated ahead of time.
///
/// Deferred import evaluation: <https://tc39.es/proposal-defer-import-eval/>
extension JSRuntime {
  /// EnsureDeferredNamespaceEvaluation: evaluates the module, which must be
  /// able to run to its end now, and throws what its evaluation threw.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-ensuredeferrednamespaceevaluation>
  mutating func ensureDeferredNamespaceEvaluation(_ module: Int) throws(JSThrow) {
    var seen: Set<Int> = []
    guard isReadyForSyncExecution(module, &seen) else {
      throw makeError(
        .typeError,
        "The deferred module '\(modules[module].key)' cannot be evaluated while it or a module "
          + "it needs is evaluating or waits for top-level await")
    }
    let promise = evaluate(module)
    guard promiseState(promise) == .rejected else { return }
    heap.withInternalSlots(of: promise) { $0.values[PromiseSlot.isHandled] = .boolean(true) }
    throw JSThrow(heap.internalSlots(of: promise)?.values[PromiseSlot.result] ?? .undefined)
  }

  /// ReadyForSyncExecution: whether evaluating the module would finish at
  /// once, none of its graph evaluating already or having top-level
  /// `await`.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-readyforsyncexecution>
  private func isReadyForSyncExecution(_ module: Int, _ seen: inout Set<Int>) -> Bool {
    guard seen.insert(module).inserted else { return true }
    if isComponentEvaluated(module) { return true }
    switch modules[module].status {
    case .evaluating, .evaluatingAsync: return false
    default: break
    }
    if modules[module].declarations.hasTopLevelAwait { return false }
    return modules[module].requested.allSatisfy { isReadyForSyncExecution($0, &seen) }
  }

  /// IsModuleSCCEvaluated: whether the module's strongly connected
  /// component has finished, which a module evaluated while its cycle root
  /// still waits for top-level `await` has not.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-IsModuleSCCEvaluated>
  private func isComponentEvaluated(_ module: Int) -> Bool {
    let root = modules[module].cycleRoot ?? module
    return modules[root].status == .evaluated
  }

  /// The modules InnerModuleEvaluation evaluates for a module's requests,
  /// each once in order: a module requested eagerly, and for a deferred
  /// request only the asynchronous modules its graph holds.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-innermoduleevaluation>
  func evaluationList(of module: Int) -> [Int] {
    var list: [Int] = []
    let requests = modules[module].declarations.requestedModules
    for (index, requested) in modules[module].requested.enumerated() {
      var additions = [requested]
      if requests[index].isDeferred {
        var seen: Set<Int> = []
        additions = asynchronousTransitiveDependencies(of: requested, &seen)
      }
      for addition in additions where !list.contains(addition) { list.append(addition) }
    }
    return list
  }

  /// GatherAsynchronousTransitiveDependencies: the modules with top-level
  /// `await` that the module's graph reaches without passing through one,
  /// leaving out what is evaluating or evaluated.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-gather-asynchronous-transitive-dependencies>
  func asynchronousTransitiveDependencies(of module: Int, _ seen: inout Set<Int>) -> [Int] {
    guard seen.insert(module).inserted else { return [] }
    if modules[module].status == .evaluating || isComponentEvaluated(module) { return [] }
    if modules[module].declarations.hasTopLevelAwait { return [module] }
    var result: [Int] = []
    for requested in modules[module].requested {
      for addition in asynchronousTransitiveDependencies(of: requested, &seen)
      where !result.contains(addition) {
        result.append(addition)
      }
    }
    return result
  }
}
