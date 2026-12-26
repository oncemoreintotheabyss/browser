import JSHeap

/// Where a combinator's shared record keeps its values: the result
/// capability, [[RemainingElements]], and the values (or, for `any`, the
/// errors) list.
enum CombinatorSlot {
  /// The result capability's [[Promise]], [[Resolve]], and [[Reject]].
  static let promise = 0
  static let resolve = 1
  static let reject = 2
  /// [[RemainingElements]], a number.
  static let remaining = 3
  /// For a keyed combinator, an object whose internal slots hold each
  /// element's property key, in element order; otherwise undefined.
  static let keys = 4
  /// The values or errors list, one value per element, from here to the
  /// end.
  static let values = 5
}

/// Where one element's record keeps its values. The functions made for one
/// element (both of `allSettled`'s) share it, so [[AlreadyCalled]] is one
/// value.
enum CombinatorElementSlot {
  /// The combinator's shared record.
  static let combinator = 0
  /// [[Index]], a number.
  static let index = 1
  /// [[AlreadyCalled]], a boolean.
  static let alreadyCalled = 2
}

/// The element functions of Promise.all, allSettled, and any (ECMA-262
/// sections 27.2.4.1.3, 27.2.4.2.2, 27.2.4.2.3, and 27.2.4.3.2).
extension JSRuntime {
  /// Promise.all Resolve Element Functions.
  ///
  /// ECMA-262 section 27.2.4.1.3: <https://tc39.es/ecma262/#sec-promise.all-resolve-element-functions>
  static func promiseAllResolveElement(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let (record, index) = runtime.claimElement(call.data) else { return .undefined }
    runtime.storeElement(runtime.argument(call, 0), in: record, at: index)
    return try runtime.finishElement(record, CombinatorSlot.resolve)
  }

  /// Promise.allSettled Resolve Element Functions.
  ///
  /// ECMA-262 section 27.2.4.2.2: <https://tc39.es/ecma262/#sec-promise.allsettled-resolve-element-functions>
  static func promiseAllSettledResolveElement(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.settleElement(call, status: "fulfilled", key: "value")
  }

  /// Promise.allSettled Reject Element Functions.
  ///
  /// ECMA-262 section 27.2.4.2.3: <https://tc39.es/ecma262/#sec-promise.allsettled-reject-element-functions>
  static func promiseAllSettledRejectElement(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.settleElement(call, status: "rejected", key: "reason")
  }

  /// Promise.any Reject Element Functions.
  ///
  /// ECMA-262 section 27.2.4.3.2: <https://tc39.es/ecma262/#sec-promise.any-reject-element-functions>
  static func promiseAnyRejectElement(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let (record, index) = runtime.claimElement(call.data) else { return .undefined }
    runtime.storeElement(runtime.argument(call, 0), in: record, at: index)
    return try runtime.finishElement(record, CombinatorSlot.reject)
  }

  /// allSettled's two element functions: the element becomes an object
  /// with `status` and the value or reason under `key`.
  private mutating func settleElement(_ call: HostCall, status: String, key: String)
    throws(JSThrow) -> JSValue
  {
    guard let (record, index) = claimElement(call.data) else { return .undefined }
    let object = heap.makeObject(prototype: currentRealm.objectPrototype)
    let statusValue = JSValue.string(heap.makeString(status))
    try defineField(.object(object), heap.propertyKey("status"), statusValue)
    try defineField(.object(object), heap.propertyKey(key), argument(call, 0))
    storeElement(.object(object), in: record, at: index)
    return try finishElement(record, CombinatorSlot.resolve)
  }

  /// Sets the element's [[AlreadyCalled]], or answers nil when it was
  /// already set; else the combinator's record and the element's index.
  private mutating func claimElement(_ data: JSValue) -> (JSObject, Int)? {
    guard let element = data.object, let values = heap.internalSlots(of: element)?.values,
      values[CombinatorElementSlot.alreadyCalled].boolean == false,
      let record = values[CombinatorElementSlot.combinator].object,
      let index = values[CombinatorElementSlot.index].number
    else { return nil }
    heap.withInternalSlots(of: element) {
      $0.values[CombinatorElementSlot.alreadyCalled] = .boolean(true)
    }
    return (record, Int(index))
  }

  private mutating func storeElement(_ value: JSValue, in record: JSObject, at index: Int) {
    heap.withInternalSlots(of: record) { $0.values[CombinatorSlot.values + index] = value }
  }

  /// Counts an element done; the last one calls the capability's function
  /// at `outcome` with the values array (`all` and `allSettled`) or an
  /// AggregateError of the errors (`any`).
  private mutating func finishElement(_ record: JSObject, _ outcome: Int) throws(JSThrow)
    -> JSValue
  {
    guard decrementRemaining(record) else { return .undefined }
    return try settleCombinator(record, outcome)
  }
}

/// The shared record's operations, for the combinators and their element
/// functions.
extension JSRuntime {
  /// A new record for a combinator's result capability, with one remaining
  /// element (the iteration itself), no values, and the keys holder of a
  /// keyed combinator.
  mutating func makeCombinatorRecord(_ capability: PromiseCapability, keys: JSValue = .undefined)
    -> JSObject
  {
    makeObject(
      prototype: currentRealm.objectPrototype, slots: .promiseCombinator,
      values: capability.values + [.number(1), keys])
  }

  /// A new element record for the next element: its index is the length
  /// of the values list, which grows by one undefined.
  mutating func makeCombinatorElement(_ record: JSObject) -> JSObject {
    let count = heap.internalSlots(of: record)?.values.count ?? CombinatorSlot.values
    heap.withInternalSlots(of: record) {
      $0.values.append(.undefined)
      $0.values[CombinatorSlot.remaining] = .number(
        ($0.values[CombinatorSlot.remaining].number ?? 0) + 1)
    }
    return makeObject(
      prototype: currentRealm.objectPrototype, slots: .promiseCombinatorElement,
      values: [.object(record), .number(Double(count - CombinatorSlot.values)), .boolean(false)])
  }

  /// [[RemainingElements]].[[Value]] - 1, answering whether it reached
  /// zero.
  mutating func decrementRemaining(_ record: JSObject) -> Bool {
    var remaining = 0.0
    heap.withInternalSlots(of: record) {
      remaining = ($0.values[CombinatorSlot.remaining].number ?? 1) - 1
      $0.values[CombinatorSlot.remaining] = .number(remaining)
    }
    return remaining == 0
  }

  /// Calls the capability's function at `outcome`: [[Resolve]] with an
  /// array of the values, or [[Reject]] with an AggregateError of them.
  mutating func settleCombinator(_ record: JSObject, _ outcome: Int) throws(JSThrow) -> JSValue {
    guard let values = heap.internalSlots(of: record)?.values else { return .undefined }
    let list = Array(values[CombinatorSlot.values...])
    let result =
      if outcome == CombinatorSlot.reject {
        try makeAggregateError(list)
      } else if let keys = values[CombinatorSlot.keys].object {
        try makeKeyedResult(keys, list)
      } else {
        try makeArray(list, prototype: currentRealm.arrayPrototype)
      }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(result))
    return try callFunction(values[outcome], this: .undefined, arguments: [.object(result)])
  }

  /// A new AggregateError of the running realm with `errors` as its
  /// `errors` array and no message.
  mutating func makeAggregateError(_ errors: [JSValue]) throws(JSThrow) -> JSObject {
    let error = makeErrorObject(
      prototype: currentRealm.aggregateErrorPrototype, isMadeByConstructor: false)
    let array = try makeArray(errors, prototype: currentRealm.arrayPrototype)
    defineBuiltinProperty(error, heap.propertyKey("errors"), .object(array))
    return error
  }
}
