import JSHeap
import JSNumerics

/// The Array.prototype methods that make a new array from this one
/// (ECMA-262 section 23.1.3).
extension JSRuntime {
  mutating func installArrayCopies(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "concat", 1, context, Self.arrayConcat)
    defineMethod(prototype, "flat", 0, context, Self.arrayFlat)
    defineMethod(prototype, "flatMap", 1, context, Self.arrayFlatMap)
    defineMethod(prototype, "slice", 2, context, Self.arraySlice)
    defineMethod(prototype, "toReversed", 0, context, Self.arrayToReversed)
    defineMethod(prototype, "toSorted", 1, context, Self.arrayToSorted)
    defineMethod(prototype, "toSpliced", 2, context, Self.arrayToSpliced)
    defineMethod(prototype, "with", 2, context, Self.arrayWith)
  }

  /// Array.prototype.concat ( ...items ).
  ///
  /// ECMA-262 section 23.1.3.2: <https://tc39.es/ecma262/#sec-array.prototype.concat>
  static func arrayConcat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let object = try runtime.toObject(call.this)
    _ = runtime.heap.root(.object(object))
    let result = try runtime.arraySpeciesCreate(object, length: 0)
    _ = runtime.heap.root(.object(result))
    var count = 0
    for item in [JSValue.object(object)] + runtime.arguments(call) {
      guard let spread = item.object, try runtime.isConcatSpreadable(item) else {
        guard count < maximumSafeLength else { throw runtime.tooLong() }
        try runtime.createDataPropertyOrThrow(result, runtime.indexKey(count), item)
        count += 1
        continue
      }
      let length = try runtime.lengthOfArrayLike(spread)
      guard count + length <= maximumSafeLength else { throw runtime.tooLong() }
      for index in 0..<length {
        try runtime.countStep()
        if try runtime.hasElement(spread, index) {
          let value = try runtime.element(spread, index)
          try runtime.createDataPropertyOrThrow(result, runtime.indexKey(count), value)
        }
        count += 1
      }
    }
    try runtime.setOrThrow(result, runtime.keys.length, .number(Double(count)))
    return .object(result)
  }

  /// IsConcatSpreadable ( O ).
  private mutating func isConcatSpreadable(_ value: JSValue) throws(JSThrow) -> Bool {
    guard let object = value.object else { return false }
    let spreadable = try get(object, .symbol(symbols.isConcatSpreadable), receiver: value)
    if !spreadable.isUndefined { return toBoolean(spreadable) }
    return try isArray(value)
  }

  /// The TypeError of a result longer than 2^53 - 1.
  mutating func tooLong() -> JSThrow {
    makeError(.typeError, "The array would be longer than 2^53 - 1")
  }

  /// Array.prototype.slice ( start, end ).
  static func arraySlice(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let start = try runtime.relativeIndex(runtime.argument(call, 0), length: length, undefined: 0)
    let end = try runtime.relativeIndex(
      runtime.argument(call, 1), length: length, undefined: length)
    let count = max(end - start, 0)
    let result = try runtime.arraySpeciesCreate(object, length: count)
    _ = runtime.heap.root(.object(result))
    for offset in 0..<count {
      try runtime.countStep()
      guard try runtime.hasElement(object, start + offset) else { continue }
      let value = try runtime.element(object, start + offset)
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(offset), value)
    }
    try runtime.setOrThrow(result, runtime.keys.length, .number(Double(count)))
    return .object(result)
  }

  /// Array.prototype.flat ( [ depth ] ).
  static func arrayFlat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let depthArgument = runtime.argument(call, 0)
    let depth = depthArgument.isUndefined ? 1 : max(try runtime.integerArgument(call, 0), 0)
    let result = try runtime.arraySpeciesCreate(object, length: 0)
    _ = runtime.heap.root(.object(result))
    var flattening = Flattening(target: result, depth: depth)
    try runtime.flatten(object, length: length, into: &flattening)
    return .object(result)
  }

  /// Array.prototype.flatMap ( mapper [ , thisArg ] ).
  static func arrayFlatMap(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let mapper = try runtime.callableArgument(call, 0, "Array.prototype.flatMap")
    let result = try runtime.arraySpeciesCreate(object, length: 0)
    _ = runtime.heap.root(.object(result))
    var flattening = Flattening(
      target: result, depth: 1, mapper: mapper, thisArgument: runtime.argument(call, 1))
    try runtime.flatten(object, length: length, into: &flattening)
    return .object(result)
  }

  /// FlattenIntoArray's state: where elements go, how deep to go, and the
  /// mapper of `flatMap`.
  struct Flattening {
    var target: JSObject
    var depth: Double
    var mapper = JSValue.undefined
    var thisArgument = JSValue.undefined
    var targetIndex = 0
  }

  /// FlattenIntoArray ( target, source, sourceLen, start, depth [ , mapper,
  /// thisArg ] ).
  ///
  /// ECMA-262 section 23.1.3.13.1: <https://tc39.es/ecma262/#sec-flattenintoarray>
  private mutating func flatten(_ source: JSObject, length: Int, into flattening: inout Flattening)
    throws(JSThrow)
  {
    for index in 0..<length {
      try countStep()
      guard try hasElement(source, index) else { continue }
      var element = try self.element(source, index)
      if !flattening.mapper.isUndefined {
        let arguments = [element, .number(Double(index)), .object(source)]
        element = try callFunction(
          flattening.mapper, this: flattening.thisArgument, arguments: arguments)
      }
      _ = heap.root(element)
      if flattening.depth > 0, let inner = element.object, try isArray(element) {
        guard nestedRuns < maximumNestedRuns else {
          throw makeError(.rangeError, "Maximum call stack size exceeded")
        }
        nestedRuns += 1
        defer { nestedRuns -= 1 }
        // The recursive FlattenIntoArray has no mapper.
        var nested = flattening
        nested.depth -= 1
        nested.mapper = .undefined
        try flatten(inner, length: lengthOfArrayLike(inner), into: &nested)
        flattening.targetIndex = nested.targetIndex
        continue
      }
      guard flattening.targetIndex < Self.maximumSafeLength else { throw tooLong() }
      try createDataPropertyOrThrow(flattening.target, indexKey(flattening.targetIndex), element)
      flattening.targetIndex += 1
    }
  }

  /// Array.prototype.toReversed ( ).
  static func arrayToReversed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let result = try runtime.arrayCreate(length)
    _ = runtime.heap.root(.object(result))
    for index in 0..<length {
      try runtime.countStep()
      let value = try runtime.element(object, length - 1 - index)
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(index), value)
    }
    return .object(result)
  }

  /// Array.prototype.with ( index, value ).
  static func arrayWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let relative = try runtime.integerArgument(call, 0)
    let actual = relative >= 0 ? relative : Double(length) + relative
    guard actual >= 0, actual < Double(length) else {
      throw runtime.makeError(.rangeError, "Invalid index")
    }
    let result = try runtime.arrayCreate(length)
    _ = runtime.heap.root(.object(result))
    for index in 0..<length {
      try runtime.countStep()
      let value =
        index == Int(actual) ? runtime.argument(call, 1) : try runtime.element(object, index)
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(index), value)
    }
    return .object(result)
  }

  /// Array.prototype.toSpliced ( start, skipCount, ...items ).
  static func arrayToSpliced(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let start = try runtime.relativeIndex(runtime.argument(call, 0), length: length, undefined: 0)
    let items = Array(runtime.arguments(call).dropFirst(2))
    let skipCount: Int
    switch call.argumentCount {
    case 0: skipCount = 0
    case 1: skipCount = length - start
    default:
      let skip = try runtime.integerArgument(call, 1)
      skipCount = Int(min(max(skip, 0), Double(length - start)))
    }
    let newLength = length + items.count - skipCount
    guard newLength <= maximumSafeLength else { throw runtime.tooLong() }
    let result = try runtime.arrayCreate(newLength)
    _ = runtime.heap.root(.object(result))
    var position = 0
    func append(_ runtime: inout JSRuntime, _ value: JSValue) throws(JSThrow) {
      try runtime.countStep()
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(position), value)
      position += 1
    }
    for index in 0..<start { try append(&runtime, runtime.element(object, index)) }
    for item in items { try append(&runtime, item) }
    for index in (start + skipCount)..<length {
      try append(&runtime, runtime.element(object, index))
    }
    return .object(result)
  }
}
