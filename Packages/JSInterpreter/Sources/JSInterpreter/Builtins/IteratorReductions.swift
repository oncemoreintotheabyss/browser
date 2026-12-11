import JSHeap

/// The eager methods of %Iterator.prototype%, which run the iterator at
/// once: `every`, `find`, `forEach`, `reduce`, `some`, and `toArray`
/// (ECMA-262 section 27.1.4).
extension JSRuntime {
  mutating func installIteratorReductions(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "every", 1, context, Self.iteratorEvery)
    defineMethod(prototype, "find", 1, context, Self.iteratorFind)
    defineMethod(prototype, "forEach", 1, context, Self.iteratorForEach)
    defineMethod(prototype, "reduce", 1, context, Self.iteratorReduce)
    defineMethod(prototype, "some", 1, context, Self.iteratorSome)
    defineMethod(prototype, "toArray", 0, context, Self.iteratorToArray)
  }

  /// Iterator.prototype.every ( predicate ).
  ///
  /// ECMA-262 section 27.1.4.3: <https://tc39.es/ecma262/#sec-iterator.prototype.every>
  static func iteratorEvery(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let found = try runtime.findInIterator(call, "every") { runtime, result in
      !runtime.toBoolean(result)
    }
    return .boolean(found == nil)
  }

  /// Iterator.prototype.find ( predicate ).
  ///
  /// ECMA-262 section 27.1.4.5: <https://tc39.es/ecma262/#sec-iterator.prototype.find>
  static func iteratorFind(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    try runtime.findInIterator(call, "find") { runtime, result in runtime.toBoolean(result) }
      ?? .undefined
  }

  /// Iterator.prototype.some ( predicate ).
  ///
  /// ECMA-262 section 27.1.4.11: <https://tc39.es/ecma262/#sec-iterator.prototype.some>
  static func iteratorSome(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let found = try runtime.findInIterator(call, "some") { runtime, result in
      runtime.toBoolean(result)
    }
    return .boolean(found != nil)
  }

  /// Iterator.prototype.forEach ( procedure ).
  ///
  /// ECMA-262 section 27.1.4.7: <https://tc39.es/ecma262/#sec-iterator.prototype.foreach>
  static func iteratorForEach(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    _ = try runtime.findInIterator(call, "forEach") { _, _ in false }
    return .undefined
  }

  /// Iterator.prototype.reduce ( reducer [ , initialValue ] ).
  ///
  /// ECMA-262 section 27.1.4.9: <https://tc39.es/ecma262/#sec-iterator.prototype.reduce>
  static func iteratorReduce(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (object, reducer) = try runtime.iteratorAndCallback(call, "reduce")
    let (iterator, next) = try runtime.iteratorDirect(object)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let accumulator = runtime.heap.root(runtime.argument(call, 1))
    var counter = 0.0
    if call.argumentCount < 2 {
      guard let first = try runtime.iteratorStepValue(iterator, next: next) else {
        throw runtime.makeError(.typeError, "Reduce of an empty iterator with no initial value")
      }
      runtime.heap[accumulator] = first
      counter = 1
    }
    while true {
      try runtime.countStep()
      guard let value = try runtime.iteratorStepValue(iterator, next: next) else {
        return runtime.heap[accumulator]
      }
      runtime.heap[accumulator] = try runtime.callClosingIterator(
        iterator, reducer, [runtime.heap[accumulator], value, .number(counter)])
      counter += 1
    }
  }

  /// Iterator.prototype.toArray ( ).
  ///
  /// ECMA-262 section 27.1.4.12: <https://tc39.es/ecma262/#sec-iterator.prototype.toarray>
  static func iteratorToArray(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let object = try runtime.thisObject(call, "Iterator.prototype.toArray")
    let (iterator, next) = try runtime.iteratorDirect(object)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(next)
    var items: [JSValue] = []
    while true {
      try runtime.countStep()
      guard let value = try runtime.iteratorStepValue(iterator, next: next) else {
        return try runtime.arrayFromList(items)
      }
      _ = runtime.heap.root(value)
      items.append(value)
    }
  }

  /// The loop of every, find, forEach, and some: calls the predicate with
  /// each value and the counter until `stops` says its result ends the
  /// search, then closes the iterator and returns that value; nil when the
  /// iterator ran out first.
  private mutating func findInIterator(
    _ call: HostCall,
    _ method: String,
    stops: (inout JSRuntime, JSValue) -> Bool
  ) throws(JSThrow) -> JSValue? {
    let (object, predicate) = try iteratorAndCallback(call, method)
    let (iterator, next) = try iteratorDirect(object)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(next)
    var counter = 0.0
    while true {
      try countStep()
      guard let value = try iteratorStepValue(iterator, next: next) else { return nil }
      _ = heap.root(value)
      let result = try callClosingIterator(iterator, predicate, [value, .number(counter)])
      if stops(&self, result) {
        try closeIterator(iterator)
        return value
      }
      counter += 1
    }
  }

  /// The steps every method that takes a callback starts with: `this` must
  /// be an object and the callback callable, or the iterator is closed and
  /// a TypeError thrown.
  private mutating func iteratorAndCallback(_ call: HostCall, _ method: String) throws(JSThrow)
    -> (JSObject, JSValue)
  {
    let object = try thisObject(call, "Iterator.prototype.\(method)")
    let callback = argument(call, 0)
    guard heap.isCallable(callback) else {
      closeIteratorAfterThrow(call.this)
      throw makeError(
        .typeError, "Iterator.prototype.\(method): \(display(callback)) is not a function")
    }
    return (object, callback)
  }

  /// Calls `function` with `arguments`, closing the iterator if it throws
  /// (IfAbruptCloseIterator).
  mutating func callClosingIterator(
    _ iterator: JSValue,
    _ function: JSValue,
    _ arguments: [JSValue]
  ) throws(JSThrow) -> JSValue {
    do {
      return try callFunction(function, this: .undefined, arguments: arguments)
    } catch {
      closeIteratorAfterThrow(iterator)
      throw error
    }
  }
}
