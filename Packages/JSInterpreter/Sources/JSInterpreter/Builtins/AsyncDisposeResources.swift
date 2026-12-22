import JSHeap

/// Where an async DisposeResources is: the resources still to dispose, the
/// completion so far, and the promise it settles when done. The
/// specification awaits inside DisposeResources; here each Await stores
/// this record and resumes from a promise reaction.
struct AsyncDisposeRecord {
  /// Resolved with undefined, or rejected with the completion's error,
  /// once every resource is disposed.
  var capability: PromiseCapability
  /// How many resources, from the oldest, are not disposed yet.
  var remaining: Int
  /// The throw completion so far, undefined while the completion is normal.
  var error: JSValue = .undefined
  var hasError = false
  var needsAwait = false
  var hasAwaited = false
  /// The DisposableResource Records, three values each, oldest first.
  var resources: [JSValue]

  static let headerWidth = 8

  init(capability: PromiseCapability, resources: [JSValue]) {
    self.capability = capability
    self.resources = resources
    remaining = resources.count / 3
  }

  init?(_ slots: InternalSlots) {
    guard slots.kind == InternalSlotKind.asyncDisposeResources.rawValue,
      slots.values.count >= Self.headerWidth
    else { return nil }
    let values = slots.values
    capability = PromiseCapability(promise: values[0], resolve: values[1], reject: values[2])
    remaining = Int(values[3].number ?? 0)
    error = values[4]
    hasError = values[5].boolean == true
    needsAwait = values[6].boolean == true
    hasAwaited = values[7].boolean == true
    resources = Array(values[Self.headerWidth...])
  }

  var values: [JSValue] {
    capability.values + [
      .number(Double(remaining)), error, .boolean(hasError), .boolean(needsAwait),
      .boolean(hasAwaited),
    ] + resources
  }

  /// Adds a throw completion: the first error as it is, each later one
  /// suppressing the one before.
  mutating func add(_ thrown: JSValue, _ runtime: inout JSRuntime) {
    if hasError {
      error = runtime.makeSuppressedError(error: thrown, suppressed: error)
    } else {
      error = thrown
      hasError = true
    }
  }
}

/// DisposeResources for a capability that may hold async-dispose
/// resources, awaiting each async-dispose method's result.
extension JSRuntime {
  /// DisposeResources ( disposeCapability, completion ) with a normal
  /// completion, or a throw one if `completion` is given, settling
  /// `promise` with its result: undefined, or the error the completion and
  /// the methods threw.
  ///
  /// ECMA-262 section 7.5.6: <https://tc39.es/ecma262/#sec-disposeresources>
  mutating func disposeResourcesAsync(
    _ disposeCapability: JSObject,
    completion: JSThrow? = nil,
    settling promise: PromiseCapability
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let resources = heap.internalSlots(of: disposeCapability)?.values ?? []
    heap.withInternalSlots(of: disposeCapability) { $0.values = [] }
    var record = AsyncDisposeRecord(capability: promise, resources: resources)
    if let completion { record.add(completion.value, &self) }
    let state = heap.makeObject(prototype: nil)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.asyncDisposeResources.rawValue, values: record.values),
      of: state)
    _ = heap.root(.object(state))
    try continueAsyncDispose(state, &record)
  }

  /// The fulfilled reaction of each Await: goes on with the next resource.
  static func asyncDisposeResourcesFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeAsyncDispose(call, rejection: nil)
    return .undefined
  }

  /// The rejected reaction of each Await: the method's result rejected.
  static func asyncDisposeResourcesRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeAsyncDispose(call, rejection: runtime.argument(call, 0))
    return .undefined
  }

  private mutating func resumeAsyncDispose(_ call: HostCall, rejection: JSValue?) throws(JSThrow) {
    guard let state = call.data.object, let slots = heap.internalSlots(of: state),
      var record = AsyncDisposeRecord(slots)
    else { return }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    if let rejection {
      _ = heap.root(rejection)
      record.add(rejection, &self)
      _ = heap.root(record.error)
    }
    try continueAsyncDispose(state, &record)
  }

  /// Step 3 from the next resource, newest first, up to an Await or the
  /// end.
  private mutating func continueAsyncDispose(_ state: JSObject, _ record: inout AsyncDisposeRecord)
    throws(JSThrow)
  {
    while record.remaining > 0 {
      let start = (record.remaining - 1) * 3
      let isAsync = record.resources[start + 2].boolean == true
      if !isAsync, record.needsAwait, !record.hasAwaited {
        record.needsAwait = false
        try awaitAsyncDispose(.undefined, state, &record)
        return
      }
      record.remaining -= 1
      let method = record.resources[start + 1]
      if method.isUndefined {
        record.needsAwait = true
        continue
      }
      do throws(JSThrow) {
        let result = try callFunction(method, this: record.resources[start], arguments: [])
        if isAsync {
          record.hasAwaited = true
          try awaitAsyncDispose(result, state, &record)
          return
        }
      } catch {
        _ = heap.root(error.value)
        record.add(error.value, &self)
        _ = heap.root(record.error)
      }
    }
    if record.needsAwait, !record.hasAwaited {
      record.needsAwait = false
      try awaitAsyncDispose(.undefined, state, &record)
      return
    }
    try settleAsyncDispose(record)
  }

  /// Await ( value ) up to suspending: stores the record, and resumes from
  /// `value` as a %Promise%.
  ///
  /// ECMA-262 section 6.2.3.1: <https://tc39.es/ecma262/#await>
  private mutating func awaitAsyncDispose(
    _ value: JSValue,
    _ state: JSObject,
    _ record: inout AsyncDisposeRecord
  ) throws(JSThrow) {
    _ = heap.root(value)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.asyncDisposeResources.rawValue, values: record.values),
      of: state)
    let constructor = JSValue.object(currentRealm[.promiseConstructor])
    guard let promise = try promiseResolve(constructor, value).object else { return }
    _ = heap.root(.object(promise))
    let onFulfilled = makeClosure(.asyncDisposeResourcesFulfilled, length: 1, data: .object(state))
    _ = heap.root(.object(onFulfilled))
    let onRejected = makeClosure(.asyncDisposeResourcesRejected, length: 1, data: .object(state))
    performPromiseThen(promise, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
  }

  /// Settles the promise with the completion.
  private mutating func settleAsyncDispose(_ record: AsyncDisposeRecord) throws(JSThrow) {
    if record.hasError {
      _ = try callFunction(record.capability.reject, this: .undefined, arguments: [record.error])
    } else {
      _ = try callFunction(record.capability.resolve, this: .undefined, arguments: [.undefined])
    }
  }
}
