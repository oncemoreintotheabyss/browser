import JSHeap

/// WeakMap and WeakSet objects (ECMA-262 sections 24.3 and 24.4), on the
/// heap's ephemerons: an entry lives only as long as its key.
extension JSRuntime {
  mutating func installWeakCollections(_ context: inout RealmContext) {
    let mapPrototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(mapPrototype))
    context.realm.intrinsics[.weakMapPrototype] = mapPrototype
    defineConstructor("WeakMap", 0, prototype: mapPrototype, context, Self.weakMapConstructor)
    defineMethod(mapPrototype, "delete", 1, context, Self.weakDelete(.weakMap))
    defineMethod(mapPrototype, "get", 1, context, Self.weakMapGet)
    defineMethod(mapPrototype, "getOrInsert", 2, context, Self.weakMapGetOrInsert)
    defineMethod(mapPrototype, "getOrInsertComputed", 2, context, Self.weakMapGetOrInsertComputed)
    defineMethod(mapPrototype, "has", 1, context, Self.weakHas(.weakMap))
    defineMethod(mapPrototype, "set", 2, context, Self.weakMapSet)
    defineToStringTag(mapPrototype, "WeakMap")
    let setPrototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(setPrototype))
    context.realm.intrinsics[.weakSetPrototype] = setPrototype
    defineConstructor("WeakSet", 0, prototype: setPrototype, context, Self.weakSetConstructor)
    defineMethod(setPrototype, "add", 1, context, Self.weakSetAdd)
    defineMethod(setPrototype, "delete", 1, context, Self.weakDelete(.weakSet))
    defineMethod(setPrototype, "has", 1, context, Self.weakHas(.weakSet))
    defineToStringTag(setPrototype, "WeakSet")
  }

  /// CanBeHeldWeakly ( v ): an object, or a symbol `Symbol.for` did not
  /// make.
  ///
  /// ECMA-262 section 9.13: <https://tc39.es/ecma262/#sec-canbeheldweakly>
  func canBeHeldWeakly(_ value: JSValue) -> Bool {
    if value.isObject { return true }
    if let symbol = value.symbol { return !isRegistered(symbol) }
    return false
  }

  /// WeakMap ( [ iterable ] ).
  static func weakMapConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let map = try runtime.makeCollection(call, .weakMap, "WeakMap") { $0[.weakMapPrototype] }
    let iterable = runtime.argument(call, 0)
    if iterable.isNullish { return .object(map) }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(map))
    let adder = try runtime.get(map, runtime.heap.propertyKey("set"), receiver: .object(map))
    guard runtime.heap.isCallable(adder) else {
      throw runtime.makeError(.typeError, "WeakMap.prototype.set is not a function")
    }
    _ = runtime.heap.root(adder)
    try runtime.forEachEntry(of: iterable) { runtime, key, value throws(JSThrow) in
      _ = try runtime.callFunction(adder, this: .object(map), arguments: [key, value])
    }
    return .object(map)
  }

  /// WeakSet ( [ iterable ] ).
  static func weakSetConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let set = try runtime.makeCollection(call, .weakSet, "WeakSet") { $0[.weakSetPrototype] }
    let iterable = runtime.argument(call, 0)
    if iterable.isNullish { return .object(set) }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(set))
    let adder = try runtime.get(set, runtime.heap.propertyKey("add"), receiver: .object(set))
    guard runtime.heap.isCallable(adder) else {
      throw runtime.makeError(.typeError, "WeakSet.prototype.add is not a function")
    }
    _ = runtime.heap.root(adder)
    try runtime.forEachValue(of: iterable) { runtime, value throws(JSThrow) in
      _ = try runtime.callFunction(adder, this: .object(set), arguments: [value])
    }
    return .object(set)
  }

  /// WeakMap.prototype.delete and WeakSet.prototype.delete.
  static func weakDelete(_ kind: InternalSlotKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let collection = try runtime.thisCollection(call, kind, "delete")
      let key = runtime.argument(call, 0)
      guard runtime.canBeHeldWeakly(key) else { return .false }
      let removed = runtime.heap.withInternalSlots(of: collection) {
        $0.ephemerons.removeValue(forKey: key) != nil
      }
      return .boolean(removed ?? false)
    }
  }

  /// WeakMap.prototype.has and WeakSet.prototype.has.
  static func weakHas(_ kind: InternalSlotKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let collection = try runtime.thisCollection(call, kind, "has")
      let key = runtime.argument(call, 0)
      return .boolean(runtime.heap.internalSlots(of: collection)?.ephemerons[key] != nil)
    }
  }

  /// WeakMap.prototype.get ( key ).
  static func weakMapGet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .weakMap, "WeakMap.prototype.get")
    return runtime.heap.internalSlots(of: map)?.ephemerons[runtime.argument(call, 0)] ?? .undefined
  }

  /// WeakMap.prototype.getOrInsert ( key, value ).
  static func weakMapGetOrInsert(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let map = try runtime.thisCollection(call, .weakMap, "WeakMap.prototype.getOrInsert")
    let key = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(key) else {
      throw runtime.makeError(.typeError, "Invalid value used as weak map key")
    }
    if let existing = runtime.heap.internalSlots(of: map)?.ephemerons[key] { return existing }
    let value = runtime.argument(call, 1)
    runtime.heap.withInternalSlots(of: map) { $0.ephemerons[key] = value }
    return value
  }

  /// WeakMap.prototype.getOrInsertComputed ( key, callbackfn ).
  static func weakMapGetOrInsertComputed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let map = try runtime.thisCollection(call, .weakMap, "WeakMap.prototype.getOrInsertComputed")
    let callback = try runtime.callableArgument(call, 1, "WeakMap.prototype.getOrInsertComputed")
    let key = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(key) else {
      throw runtime.makeError(.typeError, "Invalid value used as weak map key")
    }
    if let existing = runtime.heap.internalSlots(of: map)?.ephemerons[key] { return existing }
    let value = try runtime.callFunction(callback, this: .undefined, arguments: [key])
    runtime.heap.withInternalSlots(of: map) { $0.ephemerons[key] = value }
    return value
  }

  /// WeakMap.prototype.set ( key, value ).
  static func weakMapSet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let map = try runtime.thisCollection(call, .weakMap, "WeakMap.prototype.set")
    let key = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(key) else {
      throw runtime.makeError(.typeError, "Invalid value used as weak map key")
    }
    let value = runtime.argument(call, 1)
    runtime.heap.withInternalSlots(of: map) { $0.ephemerons[key] = value }
    return .object(map)
  }

  /// WeakSet.prototype.add ( value ).
  static func weakSetAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let set = try runtime.thisCollection(call, .weakSet, "WeakSet.prototype.add")
    let value = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(value) else {
      throw runtime.makeError(.typeError, "Invalid value used in weak set")
    }
    runtime.heap.withInternalSlots(of: set) { $0.ephemerons[value] = .undefined }
    return .object(set)
  }
}
