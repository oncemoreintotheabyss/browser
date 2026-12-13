import JSHeap

/// The Object constructor's functions that copy, list, and compare
/// (ECMA-262 section 20.1.2).
extension JSRuntime {
  mutating func installObjectStatics(_ object: JSObject, _ context: RealmContext) {
    defineMethod(object, "assign", 2, context, Self.objectAssign)
    defineMethod(object, "defineProperties", 2, context, Self.objectDefineProperties)
    defineMethod(object, "entries", 1, context, Self.objectEntries)
    defineMethod(object, "fromEntries", 1, context, Self.objectFromEntries)
    defineMethod(
      object, "getOwnPropertyDescriptors", 1, context, Self.objectGetOwnPropertyDescriptors)
    defineMethod(object, "getOwnPropertySymbols", 1, context, Self.objectGetOwnPropertySymbols)
    defineMethod(object, "groupBy", 2, context, Self.objectGroupBy)
    defineMethod(object, "hasOwn", 2, context, Self.objectHasOwn)
    defineMethod(object, "is", 2, context, Self.objectIs)
    defineMethod(object, "isFrozen", 1, context, Self.objectIsFrozen)
    defineMethod(object, "isSealed", 1, context, Self.objectIsSealed)
    defineMethod(object, "seal", 1, context, Self.objectSeal)
    defineMethod(object, "values", 1, context, Self.objectValues)
  }

  /// Object.assign ( target, ...sources ).
  ///
  /// ECMA-262 section 20.1.2.1: <https://tc39.es/ecma262/#sec-object.assign>
  static func objectAssign(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let target = try runtime.toObject(runtime.argument(call, 0))
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(target))
    for source in runtime.arguments(call).dropFirst() where !source.isNullish {
      let from = try runtime.toObject(source)
      _ = runtime.heap.root(.object(from))
      for key in try runtime.ownPropertyKeys(from) {
        guard try runtime.isEnumerableOwnProperty(from, key) else { continue }
        let value = try runtime.get(from, key, receiver: .object(from))
        try runtime.setOrThrow(target, key, value)
      }
    }
    return .object(target)
  }

  /// Object.defineProperties ( O, Properties ).
  ///
  /// ECMA-262 section 20.1.2.3: <https://tc39.es/ecma262/#sec-object.defineproperties>
  static func objectDefineProperties(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let object = runtime.argument(call, 0).object else {
      throw runtime.makeError(.typeError, "Object.defineProperties called on non-object")
    }
    try runtime.defineProperties(object, runtime.argument(call, 1))
    return .object(object)
  }

  /// ObjectDefineProperties ( O, Properties ): every descriptor is read
  /// before any is defined.
  ///
  /// ECMA-262 section 20.1.2.3.1: <https://tc39.es/ecma262/#sec-objectdefineproperties>
  mutating func defineProperties(_ object: JSObject, _ properties: JSValue) throws(JSThrow) {
    let props = try toObject(properties)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(props))
    var descriptors: [(PropertyKey, PropertyDescriptor)] = []
    for key in try ownPropertyKeys(props) {
      guard try isEnumerableOwnProperty(props, key) else { continue }
      let descriptorObject = try get(props, key, receiver: .object(props))
      _ = heap.root(descriptorObject)
      let descriptor = try toPropertyDescriptor(descriptorObject)
      for value in [descriptor.value, descriptor.getter, descriptor.setter] {
        if let value { _ = heap.root(value) }
      }
      descriptors.append((key, descriptor))
    }
    for (key, descriptor) in descriptors {
      try definePropertyOrThrow(object, key, descriptor)
    }
  }

  /// Object.entries ( O ).
  static func objectEntries(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.enumerableOwnProperties(runtime.argument(call, 0), entries: true)
  }

  /// Object.values ( O ).
  static func objectValues(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.enumerableOwnProperties(runtime.argument(call, 0), entries: false)
  }

  /// EnumerableOwnProperties ( O, kind ) for values or entries, as an
  /// array.
  ///
  /// ECMA-262 section 7.3.23: <https://tc39.es/ecma262/#sec-enumerableownproperties>
  mutating func enumerableOwnProperties(_ value: JSValue, entries: Bool) throws(JSThrow) -> JSValue
  {
    let object = try toObject(value)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(object))
    var results: [JSValue] = []
    for key in try ownPropertyKeys(object) where key.symbol == nil {
      guard try isEnumerableOwnProperty(object, key) else { continue }
      let property = try get(object, key, receiver: .object(object))
      let result = entries ? try arrayFromList([keyValue(key), property]) : property
      _ = heap.root(result)
      results.append(result)
    }
    return try arrayFromList(results)
  }

  /// Object.fromEntries ( iterable ).
  ///
  /// ECMA-262 section 20.1.2.7: <https://tc39.es/ecma262/#sec-object.fromentries>
  static func objectFromEntries(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let iterable = runtime.argument(call, 0)
    if iterable.isNullish {
      throw runtime.makeError(.typeError, "Object.fromEntries requires an iterable")
    }
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(object))
    try runtime.forEachEntry(of: iterable) { runtime, key, value throws(JSThrow) in
      try runtime.createDataPropertyOrThrow(object, runtime.toPropertyKey(key), value)
    }
    return .object(object)
  }

  /// Object.getOwnPropertyDescriptors ( O ).
  static func objectGetOwnPropertyDescriptors(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let object = try runtime.toObject(runtime.argument(call, 0))
    let result = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(result))
    for key in try runtime.ownPropertyKeys(object) {
      guard let descriptor = try runtime.getOwnProperty(object, key) else { continue }
      let descriptorObject = runtime.fromPropertyDescriptor(descriptor)
      try runtime.createDataPropertyOrThrow(result, key, .object(descriptorObject))
    }
    return .object(result)
  }

  /// Object.getOwnPropertySymbols ( O ).
  static func objectGetOwnPropertySymbols(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let object = try runtime.toObject(runtime.argument(call, 0))
    let symbols = try runtime.ownPropertyKeys(object).compactMap { $0.symbol.map(JSValue.symbol) }
    return try runtime.arrayFromList(symbols)
  }

  /// Object.groupBy ( items, callback ).
  ///
  /// ECMA-262 section 20.1.2.12: <https://tc39.es/ecma262/#sec-object.groupby>
  static func objectGroupBy(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let groups = try runtime.groupBy(runtime.argument(call, 0), runtime.argument(call, 1)) {
      runtime, value throws(JSThrow) in
      let key = try runtime.toPropertyKey(value)
      // Atoms and symbols are unique; an index key is canonical as a Number.
      if let index = key.arrayIndex { return .number(Double(index)) }
      return runtime.keyValue(key)
    }
    let object = runtime.heap.makeObject(prototype: nil)
    for (key, values) in groups {
      let array = try runtime.arrayFromList(values)
      try runtime.createDataPropertyOrThrow(object, runtime.toPropertyKey(key), array)
    }
    return .object(object)
  }

  /// Object.hasOwn ( O, P ).
  static func objectHasOwn(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let object = try runtime.toObject(runtime.argument(call, 0))
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    return .boolean(try runtime.hasOwnProperty(object, key))
  }

  /// Object.is ( value1, value2 ).
  static func objectIs(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .boolean(runtime.heap.sameValue(runtime.argument(call, 0), runtime.argument(call, 1)))
  }

  /// Object.isFrozen ( O ).
  static func objectIsFrozen(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = runtime.argument(call, 0).object else { return .true }
    return .boolean(try runtime.testIntegrityLevel(object, frozen: true))
  }

  /// Object.isSealed ( O ).
  static func objectIsSealed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = runtime.argument(call, 0).object else { return .true }
    return .boolean(try runtime.testIntegrityLevel(object, frozen: false))
  }

  /// Object.seal ( O ).
  static func objectSeal(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard let object = runtime.argument(call, 0).object else { return runtime.argument(call, 0) }
    guard try runtime.setIntegrityLevel(object, frozen: false) else {
      throw runtime.makeError(.typeError, "Cannot seal the object")
    }
    return .object(object)
  }
}
