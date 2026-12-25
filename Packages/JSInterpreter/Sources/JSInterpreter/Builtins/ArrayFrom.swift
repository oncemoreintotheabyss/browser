import JSHeap

/// Array.from (ECMA-262 section 23.1.2.1).
extension JSRuntime {
  /// Array.from ( items [ , mapper [ , thisArg ] ] ).
  ///
  /// ECMA-262 section 23.1.2.1: <https://tc39.es/ecma262/#sec-array.from>
  static func arrayFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let items = runtime.argument(call, 0)
    let mapper = runtime.argument(call, 1)
    if !mapper.isUndefined, !runtime.heap.isCallable(mapper) {
      throw runtime.makeError(.typeError, "Array.from: the mapper is not a function")
    }
    let iteratorMethod = try runtime.getMethod(items, .symbol(runtime.symbols.iterator))
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let mapping = (mapper: mapper, this: runtime.argument(call, 2))
    if let source = items.object, runtime.hasOriginalArrayIteration(source, iteratorMethod) {
      return try runtime.arrayFromArray(source, constructor: call.this, mapping)
    }
    if !iteratorMethod.isUndefined {
      let array = try runtime.constructOrArray(call.this, length: nil)
      _ = runtime.heap.root(.object(array))
      var index = 0
      _ = runtime.heap.root(iteratorMethod)
      try runtime.forEachValue(of: items, method: iteratorMethod) {
        runtime, value throws(JSThrow) in
        let mapped = try runtime.mapped(value, index, mapping)
        try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), mapped)
        index += 1
      }
      try runtime.setOrThrow(array, runtime.keys.length, .number(Double(index)))
      return .object(array)
    }
    let arrayLike = try runtime.toObject(items)
    _ = runtime.heap.root(.object(arrayLike))
    let length = try runtime.lengthOfArrayLike(arrayLike)
    let array = try runtime.constructOrArray(call.this, length: length)
    _ = runtime.heap.root(.object(array))
    for index in 0..<length {
      try runtime.countStep()
      let value = try runtime.element(arrayLike, index)
      let mapped = try runtime.mapped(value, index, mapping)
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), mapped)
    }
    try runtime.setOrThrow(array, runtime.keys.length, .number(Double(length)))
    return .object(array)
  }

  /// Array.from of an array iterated by the unchanged built-in Array
  /// Iterator: the same reads of `length` and each index, in the same
  /// order, without an iterator and a result object per element. When the
  /// mapper or the define throws, an Array Iterator in the state the real
  /// one would have is made and closed, so IteratorClose is the same too.
  private mutating func arrayFromArray(
    _ source: JSObject,
    constructor: JSValue,
    _ mapping: (mapper: JSValue, this: JSValue)
  ) throws(JSThrow) -> JSValue {
    let array = try constructOrArray(constructor, length: nil)
    _ = heap.root(.object(array))
    var index = 0
    while index < (try lengthOfArrayLike(source)) {
      try countStep()
      let value = try get(source, .index(UInt32(index)), receiver: .object(source))
      do {
        let mapped = try self.mapped(value, index, mapping)
        try createDataPropertyOrThrow(array, indexKey(index), mapped)
      } catch {
        let iterator = makeObject(
          prototype: currentRealm.arrayIteratorPrototype, slots: .arrayIterator,
          values: [.object(source), .number(Double(index + 1)), .number(1)])
        closeIteratorAfterThrow(.object(iterator))
        throw error
      }
      index += 1
    }
    try setOrThrow(array, keys.length, .number(Double(index)))
    return .object(array)
  }

  /// The value Array.from stores: the mapper's result, or the value itself
  /// without one.
  private mutating func mapped(
    _ value: JSValue,
    _ index: Int,
    _ mapping: (mapper: JSValue, this: JSValue)
  ) throws(JSThrow) -> JSValue {
    if mapping.mapper.isUndefined { return value }
    return try callFunction(
      mapping.mapper, this: mapping.this, arguments: [value, .number(Double(index))])
  }
}
