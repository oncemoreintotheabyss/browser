import JSHeap

/// Iterating from Swift, for built-ins that take an iterable: every value in
/// turn, with the iterator closed when the work on a value throws.
extension JSRuntime {
  /// Runs `body` on every value `iterable` produces (GetIterator, then
  /// IteratorStepValue until done). When `body` throws, the iterator is
  /// closed (IteratorClose with a throw completion) and the error rethrown.
  /// With `method`, the @@iterator method already read is the one called.
  mutating func forEachValue(
    of iterable: JSValue,
    method: JSValue? = nil,
    _ body: (inout JSRuntime, JSValue) throws(JSThrow) -> Void
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let (iterator, next) = try iteratorAndNext(of: iterable, method: method)
    _ = heap.root(iterator)
    _ = heap.root(next)
    let current = heap.root(.undefined)
    while true {
      try countStep()
      let result = try callFunction(next, this: iterator, arguments: [])
      guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
      heap[current] = result
      if toBoolean(try getValue(result, keys.done)) { return }
      let value = try getValue(result, keys.value)
      heap[current] = value
      do {
        try body(&self, value)
      } catch {
        closeIteratorAfterThrow(iterator)
        throw error
      }
    }
  }

  /// GetIteratorDirect ( obj ): the iterator and its `next` method, read
  /// once.
  ///
  /// ECMA-262 section 7.4.2: <https://tc39.es/ecma262/#sec-getiteratordirect>
  mutating func iteratorDirect(_ iterator: JSObject) throws(JSThrow) -> (JSValue, JSValue) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(iterator))
    let next = try get(iterator, keys.next, receiver: .object(iterator))
    return (.object(iterator), next)
  }

  /// GetIteratorFlattenable ( obj, primitiveHandling ): the iterator its
  /// @@iterator method returns, or the object itself when it has none.
  /// Primitives are rejected, except strings when `iteratingStrings`.
  ///
  /// ECMA-262 section 7.4.4: <https://tc39.es/ecma262/#sec-getiteratorflattenable>
  mutating func iteratorFlattenable(_ value: JSValue, iteratingStrings: Bool) throws(JSThrow)
    -> (JSValue, JSValue)
  {
    if !value.isObject, !(iteratingStrings && value.isString) {
      throw makeError(.typeError, "\(describeForError(value)) is not an iterator or iterable")
    }
    let method = try getMethod(value, .symbol(symbols.iterator))
    let iterator = method.isUndefined ? value : try callFunction(method, this: value, arguments: [])
    guard let object = iterator.object else {
      throw makeError(.typeError, "Result of the Symbol.iterator method is not an object")
    }
    return try iteratorDirect(object)
  }

  /// CreateIteratorResultObject ( value, done ).
  ///
  /// ECMA-262 section 7.4.14: <https://tc39.es/ecma262/#sec-createiterresultobject>
  mutating func iteratorResult(_ value: JSValue, done: Bool) -> JSObject {
    let result = heap.makeObject(prototype: currentRealm.objectPrototype)
    _ = try? heap.createDataProperty(result, keys.value, value)
    _ = try? heap.createDataProperty(result, keys.done, .boolean(done))
    return result
  }

  /// IteratorStepValue ( iteratorRecord ) on an iterator and its `next`
  /// method: the next value, or nil when the iterator is done.
  ///
  /// ECMA-262 section 7.4.10: <https://tc39.es/ecma262/#sec-iteratorstepvalue>
  mutating func iteratorStepValue(_ iterator: JSValue, next: JSValue) throws(JSThrow) -> JSValue? {
    guard let result = try iteratorStep(iterator, next: next) else { return nil }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(result)
    return try getValue(result, keys.value)
  }

  /// IteratorStep ( iteratorRecord ) on an iterator and its `next` method:
  /// the result object, or nil when the iterator is done.
  ///
  /// ECMA-262 section 7.4.9: <https://tc39.es/ecma262/#sec-iteratorstep>
  mutating func iteratorStep(_ iterator: JSValue, next: JSValue) throws(JSThrow) -> JSValue? {
    let result = try callFunction(next, this: iterator, arguments: [])
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(result)
    return toBoolean(try getValue(result, keys.done)) ? nil : result
  }

  /// IteratorClose ( iteratorRecord, completion ) for a throw completion:
  /// calls `return` if there is one and ignores what it does.
  ///
  /// ECMA-262 section 7.4.11: <https://tc39.es/ecma262/#sec-iteratorclose>
  mutating func closeIteratorAfterThrow(_ iterator: JSValue) {
    guard let method = try? getValue(iterator, keys.returnKey), !method.isNullish else { return }
    _ = try? callFunction(method, this: iterator, arguments: [])
  }

  /// AddEntriesFromIterable's loop: each value must be an object, whose
  /// `0` and `1` are the key and value given to `adder`.
  ///
  /// ECMA-262 section 24.1.1.2: <https://tc39.es/ecma262/#sec-add-entries-from-iterable>
  mutating func forEachEntry(
    of iterable: JSValue,
    _ adder: (inout JSRuntime, JSValue, JSValue) throws(JSThrow) -> Void
  ) throws(JSThrow) {
    try forEachValue(of: iterable) { runtime, item throws(JSThrow) in
      guard let entry = item.object else {
        throw runtime.makeError(
          .typeError, "Iterator value \(runtime.display(item)) is not an entry object")
      }
      let key = try runtime.get(entry, .index(0), receiver: item)
      let scope = runtime.heap.openRootScope()
      defer { runtime.heap.closeRootScope(scope) }
      _ = runtime.heap.root(key)
      let value = try runtime.get(entry, .index(1), receiver: item)
      _ = runtime.heap.root(value)
      try adder(&runtime, key, value)
    }
  }

  /// GroupBy ( items, callback, keyCoercion ): the groups in the order
  /// their keys first appeared. `coerce` turns the callback's result into
  /// the key (ToPropertyKey's value, or a Map key); keys are compared by
  /// identity, so `coerce` must canonicalize them.
  ///
  /// ECMA-262 section 7.3.35: <https://tc39.es/ecma262/#sec-groupby>
  mutating func groupBy(
    _ items: JSValue,
    _ callback: JSValue,
    coerce: (inout JSRuntime, JSValue) throws(JSThrow) -> JSValue
  ) throws(JSThrow) -> [(key: JSValue, values: [JSValue])] {
    if items.isNullish { throw makeError(.typeError, "groupBy requires an iterable") }
    guard heap.isCallable(callback) else {
      throw makeError(.typeError, "groupBy requires a callable callback")
    }
    var groups: [(key: JSValue, values: [JSValue])] = []
    var positions: [JSValue: Int] = [:]
    var index = 0.0
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    try forEachValue(of: items) { runtime, value throws(JSThrow) in
      _ = runtime.heap.root(value)
      let result = try runtime.callFunction(
        callback, this: .undefined, arguments: [value, .number(index)])
      let key = try coerce(&runtime, result)
      _ = runtime.heap.root(key)
      index += 1
      if let position = positions[key] {
        groups[position].values.append(value)
      } else {
        positions[key] = groups.count
        groups.append((key, [value]))
      }
    }
    return groups
  }
}
