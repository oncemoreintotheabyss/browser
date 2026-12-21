import JSHeap

/// The steps of Array.fromAsync's closure between one Await and the next.
/// Each ends at an Await (`awaitArrayFromAsync`) or by settling the
/// promise. A throw from a step rejects the promise; where the
/// specification says IfAbruptCloseAsyncIterator or AsyncIteratorClose, the
/// iterator is closed first (`closeArrayFromAsync`).
extension JSRuntime {
  /// The fulfilled reaction of each Await: resumes the closure with the value.
  static func arrayFromAsyncFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeArrayFromAsync(call, fulfilled: true)
    return .undefined
  }

  /// The rejected reaction of each Await: the Await throws the reason.
  static func arrayFromAsyncRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeArrayFromAsync(call, fulfilled: false)
    return .undefined
  }

  private mutating func resumeArrayFromAsync(_ call: HostCall, fulfilled: Bool) throws(JSThrow) {
    guard let state = call.data.object, let slots = heap.internalSlots(of: state),
      var record = ArrayFromAsyncRecord(slots)
    else { return }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let value = argument(call, 0)
    _ = heap.root(value)
    do throws(JSThrow) {
      if fulfilled {
        try continueArrayFromAsync(state, &record, with: value)
      } else {
        try throwIntoArrayFromAsync(state, &record, value)
      }
    } catch {
      try rejectArrayFromAsync(record, error.value)
    }
  }

  /// The closure after an Await that fulfilled with `value`.
  private mutating func continueArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    with value: JSValue
  ) throws(JSThrow) {
    switch record.phase {
    case .awaitingMappedElement: try defineElementArrayFromAsync(state, &record, value)
    case .awaitingMappedValue: try defineIteratedArrayFromAsync(state, &record, value)
    case .awaitingNextResult: try takeNextResultArrayFromAsync(state, &record, value)
    case .closing: try rejectArrayFromAsync(record, record.error)
    case .awaitingElement:
      guard record.isMapping else {
        try defineElementArrayFromAsync(state, &record, value)
        return
      }
      let mapped = try callFunction(
        record.mapper, this: record.thisArgument, arguments: [value, .number(Double(record.index))])
      try awaitArrayFromAsync(mapped, state, &record, .awaitingMappedElement)
    }
  }

  /// The closure after an Await that rejected with `reason`: only the
  /// mapper's result closes the iterator; AsyncIteratorClose's own Await
  /// rejects with the error that started it.
  private mutating func throwIntoArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ reason: JSValue
  ) throws(JSThrow) {
    switch record.phase {
    case .awaitingMappedValue: try closeArrayFromAsync(state, &record, reason)
    case .closing: try rejectArrayFromAsync(record, record.error)
    case .awaitingElement, .awaitingMappedElement, .awaitingNextResult:
      try rejectArrayFromAsync(record, reason)
    }
  }

  /// Steps 3.h.iv.1 to 4: the iterator's next result, awaited.
  mutating func requestNextArrayFromAsync(_ state: JSObject, _ record: inout ArrayFromAsyncRecord)
    throws(JSThrow)
  {
    try countStep()
    if Double(record.index) >= 9_007_199_254_740_991 {
      let error = makeError(.typeError, "Array.fromAsync: too many values")
      try closeArrayFromAsync(state, &record, error.value)
      return
    }
    let result = try callFunction(record.next, this: record.iterator, arguments: [])
    try awaitArrayFromAsync(result, state, &record, .awaitingNextResult)
  }

  /// Steps 3.h.iv.5 to 10: the settled next result ends the array, or its
  /// value is mapped (and the mapper's result awaited) or defined.
  private mutating func takeNextResultArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ result: JSValue
  ) throws(JSThrow) {
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
    if toBoolean(try getValue(result, keys.done)) {
      try finishArrayFromAsync(record)
      return
    }
    let value = try getValue(result, keys.value)
    _ = heap.root(value)
    guard record.isMapping else {
      try defineIteratedArrayFromAsync(state, &record, value)
      return
    }
    do throws(JSThrow) {
      let mapped = try callFunction(
        record.mapper, this: record.thisArgument, arguments: [value, .number(Double(record.index))])
      try awaitArrayFromAsync(mapped, state, &record, .awaitingMappedValue)
    } catch {
      try closeArrayFromAsync(state, &record, error.value)
    }
  }

  /// Steps 3.h.iv.11 to 13: defines A[k], closing the iterator if that
  /// throws, then asks for the next value.
  private mutating func defineIteratedArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ value: JSValue
  ) throws(JSThrow) {
    do throws(JSThrow) {
      try defineArrayFromAsyncElement(record, value)
    } catch {
      try closeArrayFromAsync(state, &record, error.value)
      return
    }
    record.index += 1
    try requestNextArrayFromAsync(state, &record)
  }

  /// Steps 3.i.vii.1 to 3, or 3.i.viii and ix once every element is done:
  /// the array-like's next element, awaited.
  mutating func requestElementArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord
  ) throws(JSThrow) {
    try countStep()
    guard record.index < record.length, let arrayLike = record.arrayLike.object else {
      try finishArrayFromAsync(record)
      return
    }
    let value = try element(arrayLike, record.index)
    try awaitArrayFromAsync(value, state, &record, .awaitingElement)
  }

  /// Steps 3.i.vii.6 and 7: defines A[k] and goes on to the next element.
  private mutating func defineElementArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ value: JSValue
  ) throws(JSThrow) {
    try defineArrayFromAsyncElement(record, value)
    record.index += 1
    try requestElementArrayFromAsync(state, &record)
  }

  private mutating func defineArrayFromAsyncElement(
    _ record: ArrayFromAsyncRecord,
    _ value: JSValue
  ) throws(JSThrow) {
    guard let array = record.array.object else { return }
    try createDataPropertyOrThrow(array, indexKey(record.index), value)
  }

  /// Sets A's length to k and fulfills the promise with A.
  private mutating func finishArrayFromAsync(_ record: ArrayFromAsyncRecord) throws(JSThrow) {
    guard let array = record.array.object else { return }
    try setOrThrow(array, keys.length, .number(Double(record.index)))
    try resolveArrayFromAsync(record)
  }

  /// AsyncIteratorClose ( iteratorRecord, completion ) with a throw
  /// completion of `reason`: calls `return` and awaits its result, then
  /// rejects with `reason` whatever happened, since a throw completion wins
  /// over anything `return` does.
  ///
  /// ECMA-262 section 7.4.13: <https://tc39.es/ecma262/#sec-asynciteratorclose>
  private mutating func closeArrayFromAsync(
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ reason: JSValue
  ) throws(JSThrow) {
    _ = heap.root(reason)
    do throws(JSThrow) {
      let method = try getMethod(record.iterator, keys.returnKey)
      if !method.isUndefined {
        let result = try callFunction(method, this: record.iterator, arguments: [])
        record.error = reason
        try awaitArrayFromAsync(result, state, &record, .closing)
        return
      }
    } catch {
      // The throw completion being closed with wins over this one.
    }
    try rejectArrayFromAsync(record, reason)
  }

  /// Await ( value ) up to suspending: stores where the closure is, and
  /// resumes it from `value` as a %Promise%.
  ///
  /// ECMA-262 section 6.2.3.1: <https://tc39.es/ecma262/#await>
  private mutating func awaitArrayFromAsync(
    _ value: JSValue,
    _ state: JSObject,
    _ record: inout ArrayFromAsyncRecord,
    _ phase: ArrayFromAsyncPhase
  ) throws(JSThrow) {
    _ = heap.root(value)
    record.phase = phase
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.arrayFromAsync.rawValue, values: record.values),
      of: state)
    let constructor = JSValue.object(currentRealm[.promiseConstructor])
    guard let promise = try promiseResolve(constructor, value).object else { return }
    _ = heap.root(.object(promise))
    let onFulfilled = makeClosure(.arrayFromAsyncFulfilled, length: 1, data: .object(state))
    _ = heap.root(.object(onFulfilled))
    let onRejected = makeClosure(.arrayFromAsyncRejected, length: 1, data: .object(state))
    performPromiseThen(promise, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
  }
}
