import JSHeap

/// %TypedArray%.from and %TypedArray%.of (ECMA-262 sections 23.2.2.1 and
/// 23.2.2.2).
extension JSRuntime {
  /// %TypedArray%.from ( source [ , mapper [ , thisArg ] ] ).
  ///
  /// ECMA-262 section 23.2.2.1: <https://tc39.es/ecma262/#sec-%typedarray%.from>
  static func typedArrayFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let constructor = call.this
    guard runtime.heap.isConstructor(constructor) else {
      throw runtime.makeError(.typeError, "TypedArray.from: `this` is not a constructor")
    }
    let mapper = runtime.argument(call, 1)
    if !mapper.isUndefined, !runtime.heap.isCallable(mapper) {
      throw runtime.makeError(.typeError, "TypedArray.from: the mapper is not a function")
    }
    let source = runtime.argument(call, 0)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let usingIterator = try runtime.getMethod(source, .symbol(runtime.symbols.iterator))
    var values: [JSValue]?
    if let object = source.object, runtime.hasOriginalArrayIteration(object, usingIterator) {
      values = try runtime.arrayValues(object)
    } else if !usingIterator.isUndefined {
      values = try runtime.valuesFromIterator(source, method: usingIterator)
    }
    let arrayLike = try runtime.toObject(source)
    var length = values?.count ?? 0
    if values == nil { length = try runtime.lengthOfArrayLike(arrayLike) }
    let target = try runtime.typedArrayCreate(
      constructor, [.number(Double(length))], forWriting: true)
    _ = runtime.heap.root(.object(target))
    let thisArgument = runtime.argument(call, 2)
    for index in 0..<length {
      try runtime.countStep()
      var value: JSValue
      if let values {
        value = values[index]
      } else {
        value = try runtime.get(arrayLike, .index(UInt32(index)), receiver: .object(arrayLike))
      }
      if !mapper.isUndefined {
        value = try runtime.callFunction(
          mapper, this: thisArgument, arguments: [value, .number(Double(index))])
      }
      try runtime.setOrThrow(target, .index(UInt32(index)), value)
    }
    return .object(target)
  }

  /// %TypedArray%.of ( ...items ).
  ///
  /// ECMA-262 section 23.2.2.2: <https://tc39.es/ecma262/#sec-%typedarray%.of>
  static func typedArrayOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard runtime.heap.isConstructor(call.this) else {
      throw runtime.makeError(.typeError, "TypedArray.of: `this` is not a constructor")
    }
    let items = runtime.arguments(call)
    let target = try runtime.typedArrayCreate(
      call.this, [.number(Double(items.count))], forWriting: true)
    for (index, item) in items.enumerated() {
      try runtime.setOrThrow(target, .index(UInt32(index)), item)
    }
    return .object(target)
  }
}
