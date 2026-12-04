import JSHeap
import JSNumerics

/// The Array constructor, the few Array.prototype methods the language
/// tests and the harness need, and array iterators (ECMA-262 sections 23.1
/// and 23.1.5).
extension JSRuntime {
  mutating func installArrayBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.arrayPrototype
    let array = defineConstructor("Array", 1, prototype: prototype, context, Self.arrayConstructor)
    defineMethod(array, "isArray", 1, context, Self.arrayIsArray)
    defineMethod(prototype, "join", 1, context, Self.arrayJoin)
    defineMethod(prototype, "map", 1, context, Self.arrayMap)
    defineMethod(prototype, "push", 1, context, Self.arrayPush)
    defineMethod(prototype, "toString", 0, context, Self.arrayToString)
    let values = defineMethod(prototype, "values", 0, context, Self.arrayValues)
    defineBuiltinProperty(prototype, .symbol(symbols.iterator), .object(values))
    context.realm.arrayValues = values
    _ = heap.makePersistentRoot(.object(values))
    defineMethod(context.realm.arrayIteratorPrototype, "next", 0, context, Self.arrayIteratorNext)
  }

  static func arrayIsArray(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    .boolean(runtime.argument(call, 0).object.map { runtime.heap.isArray($0) } ?? false)
  }

  /// Array.prototype.values ( ): CreateArrayIterator with kind value.
  static func arrayValues(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let object = try runtime.toObject(call.this)
    let iterator = runtime.heap.makeObject(prototype: runtime.currentRealm.arrayIteratorPrototype)
    runtime.defineBuiltinProperty(iterator, runtime.keys.iteratedObject, .object(object))
    runtime.defineBuiltinProperty(iterator, runtime.keys.iteratorIndex, .number(0))
    return .object(iterator)
  }

  /// %ArrayIteratorPrototype%.next ( ) for `values`.
  static func arrayIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let iterator = try runtime.thisObject(call, "Array Iterator next")
    let iterated = try runtime.get(iterator, runtime.keys.iteratedObject, receiver: call.this)
    var element = JSValue.undefined
    var done = true
    if let object = iterated.object {
      let position = try runtime.get(iterator, runtime.keys.iteratorIndex, receiver: call.this)
      let index = position.number ?? 0
      if index < Double(try runtime.lengthOfArrayLike(object)) {
        element = try runtime.get(object, runtime.indexKey(Int(index)), receiver: iterated)
        done = false
        runtime.defineBuiltinProperty(iterator, runtime.keys.iteratorIndex, .number(index + 1))
      } else {
        runtime.defineBuiltinProperty(iterator, runtime.keys.iteratedObject, .undefined)
      }
    }
    return .object(runtime.iteratorResult(element, done: done))
  }

  /// CreateIteratorResultObject ( value, done ).
  mutating func iteratorResult(_ value: JSValue, done: Bool) -> JSObject {
    let result = heap.makeObject(prototype: currentRealm.objectPrototype)
    _ = try? heap.createDataProperty(result, keys.value, value)
    _ = try? heap.createDataProperty(result, keys.done, .boolean(done))
    return result
  }

  /// LengthOfArrayLike ( obj ).
  mutating func lengthOfArrayLike(_ object: JSObject) throws(JSThrow) -> Int {
    if heap.isArray(object) { return Int(heap.length(ofArray: object)) }
    return toLength(try toNumber(get(object, keys.length, receiver: .object(object))))
  }

  /// Array ( ...values ).
  static func arrayConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let arguments = runtime.arguments(call)
    let prototype = runtime.currentRealm.arrayPrototype
    guard arguments.count == 1, let length = arguments[0].number else {
      return .object(try runtime.makeArray(arguments, prototype: prototype))
    }
    guard length >= 0, length == length.rounded(.towardZero), length <= 4_294_967_295,
      let array = try? runtime.heap.makeArray(length: UInt64(length), prototype: prototype)
    else {
      throw runtime.makeError(.rangeError, "Invalid array length")
    }
    return .object(array)
  }

  static func arrayPush(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let object = try runtime.toObject(call.this)
    var length = try runtime.lengthOfArrayLike(object)
    for item in runtime.arguments(call) {
      try runtime.countStep()
      try runtime.putValue(.object(object), runtime.indexKey(length), item, isStrict: true)
      length += 1
    }
    try runtime.putValue(
      .object(object), runtime.keys.length, .number(Double(length)), isStrict: true)
    return .number(Double(length))
  }

  static func arrayJoin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let object = try runtime.toObject(call.this)
    let length = try runtime.lengthOfArrayLike(object)
    let separatorValue = runtime.argument(call, 0)
    let separator: [UInt16] =
      separatorValue.isUndefined
      ? [0x2C] : Array(runtime.heap.codeUnits(of: try runtime.toString(separatorValue)))
    var units: [UInt16] = []
    for index in 0..<length {
      try runtime.countStep()
      if index > 0 { units += separator }
      let element = try runtime.get(object, runtime.indexKey(index), receiver: .object(object))
      if !element.isNullish { units += runtime.heap.codeUnits(of: try runtime.toString(element)) }
    }
    return .string(runtime.heap.makeString(units))
  }

  /// Array.prototype.toString ( ): `join`, or Object.prototype.toString if
  /// there is none.
  ///
  /// ECMA-262 section 23.1.3.36: <https://tc39.es/ecma262/#sec-array.prototype.tostring>
  static func arrayToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let object = try runtime.toObject(call.this)
    let join = try runtime.get(object, runtime.heap.propertyKey("join"), receiver: .object(object))
    guard runtime.heap.isCallable(join) else { return try runtime.objectToString(.object(object)) }
    return try runtime.callFunction(join, this: .object(object), arguments: [])
  }

  static func arrayMap(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let object = try runtime.toObject(call.this)
    let length = try runtime.lengthOfArrayLike(object)
    let callback = runtime.argument(call, 0)
    guard runtime.heap.isCallable(callback) else {
      throw runtime.makeError(.typeError, "The callback is not a function")
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let result = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(result))
    for index in 0..<length {
      try runtime.countStep()
      let key = runtime.indexKey(index)
      guard runtime.heap.hasProperty(object, key) else { continue }
      let element = try runtime.get(object, key, receiver: .object(object))
      let arguments = [element, .number(Double(index)), .object(object)]
      let mapped = try runtime.callFunction(
        callback, this: runtime.argument(call, 1), arguments: arguments)
      try runtime.defineField(.object(result), key, mapped)
    }
    return .object(result)
  }
}
