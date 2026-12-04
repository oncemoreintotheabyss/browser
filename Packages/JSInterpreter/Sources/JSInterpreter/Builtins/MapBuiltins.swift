import JSHeap

/// Map objects (ECMA-262 section 24.1).
extension JSRuntime {
  mutating func installMapBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.mapPrototype] = prototype
    let map = defineConstructor("Map", 0, prototype: prototype, context, Self.mapConstructor)
    defineMethod(map, "groupBy", 2, context, Self.mapGroupBy)
    defineGetter(
      map, key: .symbol(symbols.species), name: "[Symbol.species]", context, Self.returnThis)
    defineMethod(prototype, "clear", 0, context, Self.mapClear)
    defineMethod(prototype, "delete", 1, context, Self.mapDelete)
    let entries = defineMethod(
      prototype, "entries", 0, context, Self.collectionIterator(.map, .entries))
    defineMethod(prototype, "forEach", 1, context, Self.mapForEach)
    defineMethod(prototype, "get", 1, context, Self.mapGet)
    defineMethod(prototype, "getOrInsert", 2, context, Self.mapGetOrInsert)
    defineMethod(prototype, "getOrInsertComputed", 2, context, Self.mapGetOrInsertComputed)
    defineMethod(prototype, "has", 1, context, Self.mapHas)
    defineMethod(prototype, "keys", 0, context, Self.collectionIterator(.map, .keys))
    defineMethod(prototype, "set", 2, context, Self.mapSet)
    defineGetter(prototype, key: heap.propertyKey("size"), name: "size", context, Self.mapSize)
    defineMethod(prototype, "values", 0, context, Self.collectionIterator(.map, .values))
    defineBuiltinProperty(prototype, .symbol(symbols.iterator), .object(entries))
    defineToStringTag(prototype, "Map")
    context.realm.intrinsics[.mapIteratorPrototype] = makeCollectionIteratorPrototype(
      .mapIterator, tag: "Map Iterator", context)
  }

  /// Map ( [ iterable ] ).
  ///
  /// ECMA-262 section 24.1.1.1: <https://tc39.es/ecma262/#sec-map-iterable>
  static func mapConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let map = try runtime.makeCollection(call, .map, "Map") { $0[.mapPrototype] }
    let iterable = runtime.argument(call, 0)
    if iterable.isNullish { return .object(map) }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(map))
    let adder = try runtime.get(map, runtime.heap.propertyKey("set"), receiver: .object(map))
    guard runtime.heap.isCallable(adder) else {
      throw runtime.makeError(.typeError, "Map.prototype.set is not a function")
    }
    _ = runtime.heap.root(adder)
    try runtime.forEachEntry(of: iterable) { runtime, key, value throws(JSThrow) in
      _ = try runtime.callFunction(adder, this: .object(map), arguments: [key, value])
    }
    return .object(map)
  }

  /// Map.groupBy ( items, callback ).
  ///
  /// ECMA-262 section 24.1.2.1: <https://tc39.es/ecma262/#sec-map.groupby>
  static func mapGroupBy(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let groups = try runtime.groupBy(runtime.argument(call, 0), runtime.argument(call, 1)) {
      runtime, key in runtime.canonicalKey(key)
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let map = runtime.makeObject(prototype: runtime.currentRealm[.mapPrototype], slots: .map)
    _ = runtime.heap.root(.object(map))
    for (key, values) in groups {
      runtime.appendEntry(map, [key, try runtime.arrayFromList(values)])
    }
    return .object(map)
  }

  /// Map.prototype.clear ( ).
  static func mapClear(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    runtime.removeAllEntries(try runtime.thisCollection(call, .map, "Map.prototype.clear"))
    return .undefined
  }

  /// Map.prototype.delete ( key ).
  static func mapDelete(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.delete")
    guard let position = runtime.entryPosition(map, runtime.argument(call, 0)) else {
      return .false
    }
    runtime.removeEntry(map, at: position, width: 2)
    return .true
  }

  /// Map.prototype.forEach ( callback [ , thisArg ] ).
  static func mapForEach(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.forEach")
    let callback = try runtime.callableArgument(call, 0, "Map.prototype.forEach")
    try runtime.forEachCollectionEntry(map, width: 2, callback, this: runtime.argument(call, 1))
    return .undefined
  }

  /// Map.prototype.get ( key ).
  static func mapGet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.get")
    guard let position = runtime.entryPosition(map, runtime.argument(call, 0)) else {
      return .undefined
    }
    return runtime.heap.internalSlots(of: map)?.values[position + 1] ?? .undefined
  }

  /// Map.prototype.getOrInsert ( key, value ).
  static func mapGetOrInsert(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.getOrInsert")
    let key = runtime.argument(call, 0)
    if let position = runtime.entryPosition(map, key) {
      return runtime.heap.internalSlots(of: map)?.values[position + 1] ?? .undefined
    }
    runtime.appendEntry(map, [key, runtime.argument(call, 1)])
    return runtime.argument(call, 1)
  }

  /// Map.prototype.getOrInsertComputed ( key, callbackfn ): the callback's
  /// value is stored even if the callback itself added the key.
  static func mapGetOrInsertComputed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.getOrInsertComputed")
    let callback = try runtime.callableArgument(call, 1, "Map.prototype.getOrInsertComputed")
    let key = runtime.canonicalKey(runtime.argument(call, 0))
    if let position = runtime.entryPosition(map, key) {
      return runtime.heap.internalSlots(of: map)?.values[position + 1] ?? .undefined
    }
    let value = try runtime.callFunction(callback, this: .undefined, arguments: [key])
    if let position = runtime.entryPosition(map, key) {
      runtime.heap.withInternalSlots(of: map) { $0.values[position + 1] = value }
    } else {
      runtime.appendEntry(map, [key, value])
    }
    return value
  }

  /// Map.prototype.has ( key ).
  static func mapHas(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.has")
    return .boolean(runtime.entryPosition(map, runtime.argument(call, 0)) != nil)
  }

  /// Map.prototype.set ( key, value ).
  static func mapSet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .map, "Map.prototype.set")
    let key = runtime.argument(call, 0)
    let value = runtime.argument(call, 1)
    if let position = runtime.entryPosition(map, key) {
      runtime.heap.withInternalSlots(of: map) { $0.values[position + 1] = value }
    } else {
      runtime.appendEntry(map, [key, value])
    }
    return .object(map)
  }

  /// get Map.prototype.size.
  static func mapSize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .number(
      Double(runtime.entryCount(try runtime.thisCollection(call, .map, "Map.prototype.size"))))
  }
}
