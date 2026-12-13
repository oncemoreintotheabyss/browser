import JSHeap

/// Which of Promise's combinators is iterating.
enum PromiseCombinator {
  case all
  case allSettled
  case any
  case race
}

/// Promise.all, allSettled, any, and race (ECMA-262 sections 27.2.4.1 to
/// 27.2.4.3 and 27.2.4.5), which share their steps but for what each
/// element is given and what the end of the iteration does.
extension JSRuntime {
  /// Promise.all ( iterable ).
  ///
  /// ECMA-262 section 27.2.4.1: <https://tc39.es/ecma262/#sec-promise.all>
  static func promiseAll(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try runtime.runCombinator(.all, call)
  }

  /// Promise.allSettled ( iterable ).
  ///
  /// ECMA-262 section 27.2.4.2: <https://tc39.es/ecma262/#sec-promise.allsettled>
  static func promiseAllSettled(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.runCombinator(.allSettled, call)
  }

  /// Promise.any ( iterable ).
  ///
  /// ECMA-262 section 27.2.4.3: <https://tc39.es/ecma262/#sec-promise.any>
  static func promiseAny(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try runtime.runCombinator(.any, call)
  }

  /// Promise.race ( iterable ).
  ///
  /// ECMA-262 section 27.2.4.5: <https://tc39.es/ecma262/#sec-promise.race>
  static func promiseRace(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try runtime.runCombinator(.race, call)
  }

  /// The steps the four share: NewPromiseCapability, GetPromiseResolve,
  /// GetIterator, and the combinator's Perform operation, with an abrupt
  /// completion rejecting the promise (IfAbruptRejectPromise).
  private mutating func runCombinator(_ combinator: PromiseCombinator, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let constructor = call.this
    let capability = try newPromiseCapability(constructor)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    for value in capability.values { _ = heap.root(value) }
    do {
      let promiseResolve = try getPromiseResolve(constructor)
      _ = heap.root(promiseResolve)
      let (iterator, next) = try iteratorAndNext(of: argument(call, 0))
      _ = heap.root(iterator)
      _ = heap.root(next)
      let iteration = CombinatorIteration(
        combinator: combinator, constructor: constructor, promiseResolve: promiseResolve,
        iterator: iterator, next: next)
      try performCombinator(iteration, capability)
    } catch {
      if isInterrupted { throw error }
      _ = try callFunction(capability.reject, this: .undefined, arguments: [error.value])
    }
    return capability.promise
  }

  /// GetPromiseResolve ( promiseConstructor ).
  ///
  /// ECMA-262 section 27.2.4.1.1: <https://tc39.es/ecma262/#sec-getpromiseresolve>
  private mutating func getPromiseResolve(_ constructor: JSValue) throws(JSThrow) -> JSValue {
    let resolve = try getValue(constructor, heap.propertyKey("resolve"))
    guard heap.isCallable(resolve) else {
      throw makeError(.typeError, "The promise constructor's resolve is not callable")
    }
    return resolve
  }

  /// PerformPromiseAll, PerformPromiseAllSettled, PerformPromiseAny, and
  /// PerformPromiseRace: each value the iterator produces becomes a
  /// promise whose `then` is given the element's functions. A throw from
  /// anything but the iterator itself closes the iterator.
  private mutating func performCombinator(
    _ iteration: CombinatorIteration, _ capability: PromiseCapability
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let record = iteration.combinator == .race ? nil : makeCombinatorRecord(capability)
    if let record { _ = heap.root(.object(record)) }
    let current = heap.root(.undefined)
    while true {
      try countStep()
      guard let value = try iteratorStepValue(iteration.iterator, next: iteration.next) else {
        try finishIteration(iteration.combinator, record)
        return
      }
      heap[current] = value
      do {
        try combineElement(value, iteration, capability, record)
      } catch {
        if !isInterrupted { closeIteratorAfterThrow(iteration.iterator) }
        throw error
      }
    }
  }

  /// One element: Call(promiseResolve, C, « value »), then Invoke its
  /// `then` with the combinator's functions for it.
  private mutating func combineElement(
    _ value: JSValue, _ iteration: CombinatorIteration, _ capability: PromiseCapability,
    _ record: JSObject?
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let nextPromise = try callFunction(
      iteration.promiseResolve, this: iteration.constructor, arguments: [value])
    _ = heap.root(nextPromise)
    var onFulfilled = capability.resolve
    var onRejected = capability.reject
    if let record {
      let element = JSValue.object(makeCombinatorElement(record))
      _ = heap.root(element)
      switch iteration.combinator {
      case .all:
        onFulfilled = .object(makeClosure(.promiseAllResolveElement, length: 1, data: element))
      case .allSettled:
        onFulfilled = .object(
          makeClosure(.promiseAllSettledResolveElement, length: 1, data: element))
        onRejected = .object(makeClosure(.promiseAllSettledRejectElement, length: 1, data: element))
      case .any:
        onRejected = .object(makeClosure(.promiseAnyRejectElement, length: 1, data: element))
      case .race: break
      }
      _ = heap.root(onFulfilled)
      _ = heap.root(onRejected)
    }
    let then = try getValue(nextPromise, keys.then)
    _ = try callFunction(then, this: nextPromise, arguments: [onFulfilled, onRejected])
  }

  /// The iterator is done: the iteration's own remaining element is
  /// counted, and if it was the last, `all` and `allSettled` resolve with
  /// the values and `any` throws an AggregateError of the errors.
  private mutating func finishIteration(_ combinator: PromiseCombinator, _ record: JSObject?)
    throws(JSThrow)
  {
    guard let record, decrementRemaining(record) else { return }
    guard combinator == .any else {
      _ = try settleCombinator(record, CombinatorSlot.resolve)
      return
    }
    let errors = Array((heap.internalSlots(of: record)?.values ?? [])[CombinatorSlot.values...])
    throw JSThrow(.object(try makeAggregateError(errors)))
  }
}

/// What a combinator's iteration needs at each element.
struct CombinatorIteration {
  var combinator: PromiseCombinator
  var constructor: JSValue
  var promiseResolve: JSValue
  var iterator: JSValue
  var next: JSValue
}
