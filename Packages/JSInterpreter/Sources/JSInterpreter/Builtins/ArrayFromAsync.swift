import JSHeap

/// Array.fromAsync (ECMA-262 section 23.1.2.2): an array from an async
/// iterable, a sync iterable, or an array-like, awaiting each value.
///
/// The specification's abstract closure runs through AsyncFunctionStart;
/// here its steps up to the first Await run in the call, and each Await
/// stores an `ArrayFromAsyncRecord` and resumes from a promise reaction
/// (`ArrayFromAsyncSteps.swift`). Anything the closure throws rejects the
/// returned promise.
extension JSRuntime {
  /// Array.fromAsync ( asyncItems [ , mapper [ , thisArg ] ] ).
  ///
  /// ECMA-262 section 23.1.2.2: <https://tc39.es/ecma262/#sec-array.fromasync>
  static func arrayFromAsync(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let constructor = JSValue.object(runtime.currentRealm[.promiseConstructor])
    let capability = try runtime.newPromiseCapability(constructor)
    for value in capability.values { _ = runtime.heap.root(value) }
    var record = ArrayFromAsyncRecord(
      capability: capability, mapper: runtime.argument(call, 1),
      thisArgument: runtime.argument(call, 2))
    do throws(JSThrow) {
      try runtime.startArrayFromAsync(&record, items: runtime.argument(call, 0), call.this)
    } catch {
      try runtime.rejectArrayFromAsync(record, error.value)
    }
    return capability.promise
  }

  /// The closure's steps up to its first Await: the mapper check, the
  /// iterator or the array-like, and A.
  private mutating func startArrayFromAsync(
    _ record: inout ArrayFromAsyncRecord,
    items: JSValue,
    _ constructor: JSValue
  ) throws(JSThrow) {
    if record.isMapping, !heap.isCallable(record.mapper) {
      throw makeError(.typeError, "Array.fromAsync: the mapper is not a function")
    }
    let asyncMethod = try getMethod(items, .symbol(symbols.asyncIterator))
    let syncMethod =
      asyncMethod.isUndefined ? try getMethod(items, .symbol(symbols.iterator)) : .undefined
    if asyncMethod.isUndefined, syncMethod.isUndefined {
      try startArrayFromArrayLike(&record, items: items, constructor)
      return
    }
    let iterator = try asyncIteratorFromMethods(items, asyncMethod, syncMethod)
    _ = heap.root(iterator)
    let next = try getValue(iterator, keys.next)
    _ = heap.root(next)
    record.iterator = iterator
    record.next = next
    record.array = .object(try constructOrArray(constructor, length: nil))
    _ = heap.root(record.array)
    let state = makeArrayFromAsyncState(record)
    try requestNextArrayFromAsync(state, &record)
  }

  /// The array-like branch up to its first Await (step 3.i).
  private mutating func startArrayFromArrayLike(
    _ record: inout ArrayFromAsyncRecord,
    items: JSValue,
    _ constructor: JSValue
  ) throws(JSThrow) {
    let arrayLike = try toObject(items)
    _ = heap.root(.object(arrayLike))
    record.arrayLike = .object(arrayLike)
    record.length = try lengthOfArrayLike(arrayLike)
    record.array = .object(try constructOrArray(constructor, length: record.length))
    _ = heap.root(record.array)
    let state = makeArrayFromAsyncState(record)
    try requestElementArrayFromAsync(state, &record)
  }

  /// GetIteratorFromMethod with @@asyncIterator's method, or else
  /// CreateAsyncFromSyncIterator over @@iterator's.
  ///
  /// ECMA-262 section 7.4.2: <https://tc39.es/ecma262/#sec-getiteratorfrommethod>
  private mutating func asyncIteratorFromMethods(
    _ items: JSValue,
    _ asyncMethod: JSValue,
    _ syncMethod: JSValue
  ) throws(JSThrow) -> JSValue {
    let method = asyncMethod.isUndefined ? syncMethod : asyncMethod
    let iterator = try callFunction(method, this: items, arguments: [])
    guard iterator.isObject else {
      throw makeError(.typeError, "Result of the iterator method is not an object")
    }
    if !asyncMethod.isUndefined { return iterator }
    _ = heap.root(iterator)
    let next = try getValue(iterator, keys.next)
    _ = heap.root(next)
    return .object(createAsyncFromSyncIterator(iterator, next: next))
  }

  /// The object the promise reactions capture, holding the record.
  private mutating func makeArrayFromAsyncState(_ record: ArrayFromAsyncRecord) -> JSObject {
    let state = makeObject(
      prototype: currentRealm.objectPrototype, slots: .arrayFromAsync, values: record.values)
    _ = heap.root(.object(state))
    return state
  }

  /// Settles the returned promise with A.
  mutating func resolveArrayFromAsync(_ record: ArrayFromAsyncRecord) throws(JSThrow) {
    _ = try callFunction(record.capability.resolve, this: .undefined, arguments: [record.array])
  }

  /// Rejects the returned promise: the closure threw `reason`.
  mutating func rejectArrayFromAsync(_ record: ArrayFromAsyncRecord, _ reason: JSValue)
    throws(JSThrow)
  {
    _ = try callFunction(record.capability.reject, this: .undefined, arguments: [reason])
  }
}
