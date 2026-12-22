import JSHeap

/// What happens when an async module's body settles: the modules waiting
/// only for it run, in the order they became async, or all fail with its
/// error.
extension JSRuntime {
  /// The fulfilled handler ExecuteAsyncModule adds to a module's promise.
  static func moduleAsyncFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    runtime.asyncModuleExecutionFulfilled(Int(call.data.number ?? 0))
    return .undefined
  }

  /// The rejected handler ExecuteAsyncModule adds to a module's promise.
  static func moduleAsyncRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    runtime.asyncModuleExecutionRejected(Int(call.data.number ?? 0), runtime.argument(call, 0))
    return .undefined
  }

  /// AsyncModuleExecutionFulfilled ( module ).
  ///
  /// ECMA-262 section 16.2.1.6.1.3.4: <https://tc39.es/ecma262/#sec-async-module-execution-fulfilled>
  mutating func asyncModuleExecutionFulfilled(_ module: Int) {
    if modules[module].status == .evaluated { return }
    modules[module].asyncEvaluationOrder = .done
    modules[module].status = .evaluated
    settleTopLevelPromise(module, rejection: nil)
    var available: [Int] = []
    gatherAvailableAncestors(module, &available)
    available.sort { asyncOrder(of: $0) < asyncOrder(of: $1) }
    for waiting in available where modules[waiting].status != .evaluated {
      if modules[waiting].declarations.hasTopLevelAwait {
        do {
          try executeAsyncModule(waiting)
        } catch {
          asyncModuleExecutionRejected(waiting, error.value)
        }
        continue
      }
      do {
        try executeModule(waiting)
      } catch {
        asyncModuleExecutionRejected(waiting, error.value)
        continue
      }
      modules[waiting].asyncEvaluationOrder = .done
      modules[waiting].status = .evaluated
      settleTopLevelPromise(waiting, rejection: nil)
    }
  }

  /// AsyncModuleExecutionRejected ( module, error ).
  ///
  /// ECMA-262 section 16.2.1.6.1.3.5: <https://tc39.es/ecma262/#sec-async-module-execution-rejected>
  mutating func asyncModuleExecutionRejected(_ module: Int, _ error: JSValue) {
    if modules[module].status == .evaluated { return }
    _ = heap.makePersistentRoot(error)
    modules[module].evaluationError = error
    modules[module].status = .evaluated
    modules[module].asyncEvaluationOrder = .done
    // The module's own promise is rejected before its parents', so an
    // import of it hears first.
    settleTopLevelPromise(module, rejection: error)
    for parent in modules[module].asyncParentModules {
      asyncModuleExecutionRejected(parent, error)
    }
  }

  /// GatherAvailableAncestors ( module, execList ): the modules waiting for
  /// this one that wait for nothing else now, and theirs in turn.
  ///
  /// ECMA-262 section 16.2.1.6.1.3.3: <https://tc39.es/ecma262/#sec-gather-available-ancestors>
  private mutating func gatherAvailableAncestors(_ module: Int, _ available: inout [Int]) {
    for parent in modules[module].asyncParentModules where !available.contains(parent) {
      let root = modules[parent].cycleRoot ?? parent
      guard modules[root].evaluationError == nil else { continue }
      modules[parent].pendingAsyncDependencies -= 1
      guard modules[parent].pendingAsyncDependencies == 0 else { continue }
      available.append(parent)
      if !modules[parent].declarations.hasTopLevelAwait {
        gatherAvailableAncestors(parent, &available)
      }
    }
  }

  private func asyncOrder(of module: Int) -> Int {
    if case .order(let order) = modules[module].asyncEvaluationOrder { return order }
    return Int.max
  }

  /// Fulfills or rejects the promise Evaluate made for the module, if it
  /// made one and it is still pending.
  private mutating func settleTopLevelPromise(_ module: Int, rejection: JSValue?) {
    guard let promise = modules[module].topLevelPromise, promiseState(promise) == .pending else {
      return
    }
    if let rejection {
      rejectPromise(promise, rejection)
    } else {
      fulfillPromise(promise, .undefined)
    }
  }
}
