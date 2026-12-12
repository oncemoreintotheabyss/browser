import JSHeap

/// The methods of %TypedArray%.prototype that call a function per element
/// (ECMA-262 section 23.2.3). Each validates the typed array, reads its
/// length once, and reads elements with `! Get`, which gives undefined
/// once the callback has shrunk or detached the buffer.
extension JSRuntime {
  mutating func installTypedArrayMethods(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "at", 1, context, Self.typedArrayAt)
    defineMethod(prototype, "copyWithin", 2, context, Self.typedArrayCopyWithin)
    defineMethod(prototype, "every", 1, context, Self.typedArrayEvery)
    defineMethod(prototype, "fill", 1, context, Self.typedArrayFill)
    defineMethod(prototype, "filter", 1, context, Self.typedArrayFilter)
    defineMethod(prototype, "find", 1, context, Self.typedArrayFind(.value, fromEnd: false))
    defineMethod(prototype, "findIndex", 1, context, Self.typedArrayFind(.index, fromEnd: false))
    defineMethod(prototype, "findLast", 1, context, Self.typedArrayFind(.value, fromEnd: true))
    defineMethod(
      prototype, "findLastIndex", 1, context, Self.typedArrayFind(.index, fromEnd: true))
    defineMethod(prototype, "forEach", 1, context, Self.typedArrayForEach)
    defineMethod(prototype, "includes", 1, context, Self.typedArrayIncludes)
    defineMethod(prototype, "indexOf", 1, context, Self.typedArrayIndexOf)
    defineMethod(prototype, "join", 1, context, Self.typedArrayJoin)
    defineMethod(prototype, "lastIndexOf", 1, context, Self.typedArrayLastIndexOf)
    defineMethod(prototype, "map", 1, context, Self.typedArrayMap)
    defineMethod(prototype, "reduce", 1, context, Self.typedArrayReduce(fromEnd: false))
    defineMethod(prototype, "reduceRight", 1, context, Self.typedArrayReduce(fromEnd: true))
    defineMethod(prototype, "reverse", 0, context, Self.typedArrayReverse)
    defineMethod(prototype, "set", 1, context, Self.typedArraySet)
    defineMethod(prototype, "slice", 2, context, Self.typedArraySlice)
    defineMethod(prototype, "some", 1, context, Self.typedArraySome)
    defineMethod(prototype, "sort", 1, context, Self.typedArraySort)
    defineMethod(prototype, "subarray", 2, context, Self.typedArraySubarray)
    defineMethod(prototype, "toLocaleString", 0, context, Self.typedArrayToLocaleString)
    defineMethod(prototype, "toReversed", 0, context, Self.typedArrayToReversed)
    defineMethod(prototype, "toSorted", 1, context, Self.typedArrayToSorted)
    defineMethod(prototype, "with", 2, context, Self.typedArrayWith)
  }

  /// What a find method returns.
  enum FindResult {
    case index
    case value
  }

  /// Calls the callback with each element, its index, and the typed array,
  /// until `body` says to stop; returns the index it stopped at.
  private mutating func forEachElement(
    _ call: HostCall,
    _ method: String,
    fromEnd: Bool = false,
    _ body: (inout JSRuntime, JSValue, JSValue) -> Bool
  ) throws(JSThrow) -> (JSObject, Int?) {
    let (typedArray, length) = try validateTypedArray(call.this, method)
    let callback = try callableArgument(call, 0, method)
    let thisArgument = argument(call, 1)
    for step in 0..<length {
      try countStep()
      let index = fromEnd ? length - 1 - step : step
      let value = typedArrayElement(typedArray, index)
      let result = try callFunction(
        callback, this: thisArgument, arguments: [value, .number(Double(index)), call.this])
      if body(&self, value, result) { return (typedArray, index) }
    }
    return (typedArray, nil)
  }

  /// %TypedArray%.prototype.every ( callback [ , thisArg ] ).
  ///
  /// ECMA-262 section 23.2.3.8: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.every>
  static func typedArrayEvery(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (_, stopped) = try runtime.forEachElement(call, "TypedArray.prototype.every") {
      runtime, _, result in !runtime.toBoolean(result)
    }
    return .boolean(stopped == nil)
  }

  /// %TypedArray%.prototype.some ( callback [ , thisArg ] ).
  ///
  /// ECMA-262 section 23.2.3.27: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.some>
  static func typedArraySome(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (_, stopped) = try runtime.forEachElement(call, "TypedArray.prototype.some") {
      runtime, _, result in runtime.toBoolean(result)
    }
    return .boolean(stopped != nil)
  }

  /// %TypedArray%.prototype.forEach ( callback [ , thisArg ] ).
  ///
  /// ECMA-262 section 23.2.3.15: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.foreach>
  static func typedArrayForEach(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    _ = try runtime.forEachElement(call, "TypedArray.prototype.forEach") { _, _, _ in false }
    return .undefined
  }

  /// %TypedArray%.prototype.find, findIndex, findLast, and findLastIndex.
  ///
  /// ECMA-262 section 23.2.3.11: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.find>
  static func typedArrayFind(_ result: FindResult, fromEnd: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      var found = JSValue.undefined
      let (_, index) = try runtime.forEachElement(call, "TypedArray find", fromEnd: fromEnd) {
        runtime, value, outcome in
        found = value
        return runtime.toBoolean(outcome)
      }
      switch result {
      case .index: return .number(index.map(Double.init) ?? -1)
      case .value: return index == nil ? .undefined : found
      }
    }
  }

  /// %TypedArray%.prototype.filter ( callback [ , thisArg ] ).
  ///
  /// ECMA-262 section 23.2.3.10: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.filter>
  static func typedArrayFilter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var kept: [JSValue] = []
    let (typedArray, _) = try runtime.forEachElement(call, "TypedArray.prototype.filter") {
      runtime, value, result in
      if runtime.toBoolean(result) { kept.append(value) }
      return false
    }
    let made = try runtime.typedArraySpeciesCreate(
      typedArray, [.number(Double(kept.count))], forWriting: true)
    for (index, value) in kept.enumerated() {
      try runtime.setOrThrow(made, .index(UInt32(index)), value)
    }
    return .object(made)
  }

  /// %TypedArray%.prototype.map ( callback [ , thisArg ] ).
  ///
  /// ECMA-262 section 23.2.3.22: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.map>
  static func typedArrayMap(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.map"
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method)
    let callback = try runtime.callableArgument(call, 0, method)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let made = try runtime.typedArraySpeciesCreate(
      typedArray, [.number(Double(length))], forWriting: true)
    _ = runtime.heap.root(.object(made))
    for index in 0..<length {
      try runtime.countStep()
      let value = runtime.typedArrayElement(typedArray, index)
      let mapped = try runtime.callFunction(
        callback, this: runtime.argument(call, 1),
        arguments: [value, .number(Double(index)), call.this])
      try runtime.setOrThrow(made, .index(UInt32(index)), mapped)
    }
    return .object(made)
  }

  /// %TypedArray%.prototype.reduce and reduceRight.
  ///
  /// ECMA-262 section 23.2.3.23: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.reduce>
  static func typedArrayReduce(fromEnd: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let method = fromEnd ? "TypedArray.prototype.reduceRight" : "TypedArray.prototype.reduce"
      let (typedArray, length) = try runtime.validateTypedArray(call.this, method)
      let callback = try runtime.callableArgument(call, 0, method)
      var indices = Array(0..<length)
      if fromEnd { indices.reverse() }
      var accumulator: JSValue
      if call.argumentCount >= 2 {
        accumulator = runtime.argument(call, 1)
      } else {
        guard let first = indices.first else {
          throw runtime.makeError(.typeError, "\(method) of an empty array with no initial value")
        }
        accumulator = runtime.typedArrayElement(typedArray, first)
        indices.removeFirst()
      }
      let scope = runtime.heap.openRootScope()
      defer { runtime.heap.closeRootScope(scope) }
      let rooted = runtime.heap.root(accumulator)
      for index in indices {
        try runtime.countStep()
        let value = runtime.typedArrayElement(typedArray, index)
        accumulator = try runtime.callFunction(
          callback, this: .undefined,
          arguments: [accumulator, value, .number(Double(index)), call.this])
        runtime.heap[rooted] = accumulator
      }
      return accumulator
    }
  }
}
