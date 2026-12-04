import JSHeap

/// Set objects (ECMA-262 section 24.2).
extension JSRuntime {
  mutating func installSetBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.setPrototype] = prototype
    let set = defineConstructor("Set", 0, prototype: prototype, context, Self.setConstructor)
    defineGetter(
      set, key: .symbol(symbols.species), name: "[Symbol.species]", context, Self.returnThis)
    defineMethod(prototype, "add", 1, context, Self.setAdd)
    defineMethod(prototype, "clear", 0, context, Self.setClear)
    defineMethod(prototype, "delete", 1, context, Self.setDelete)
    defineMethod(prototype, "entries", 0, context, Self.collectionIterator(.set, .entries))
    defineMethod(prototype, "forEach", 1, context, Self.setForEach)
    defineMethod(prototype, "has", 1, context, Self.setHas)
    defineGetter(prototype, key: heap.propertyKey("size"), name: "size", context, Self.setSize)
    let values = defineMethod(
      prototype, "values", 0, context, Self.collectionIterator(.set, .values))
    defineBuiltinProperty(prototype, heap.propertyKey("keys"), .object(values))
    defineBuiltinProperty(prototype, .symbol(symbols.iterator), .object(values))
    defineToStringTag(prototype, "Set")
    installSetAlgebra(prototype, context)
    context.realm.intrinsics[.setIteratorPrototype] = makeCollectionIteratorPrototype(
      .setIterator, tag: "Set Iterator", context)
  }

  /// Set ( [ iterable ] ).
  ///
  /// ECMA-262 section 24.2.2.1: <https://tc39.es/ecma262/#sec-set-iterable>
  static func setConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let set = try runtime.makeCollection(call, .set, "Set") { $0[.setPrototype] }
    let iterable = runtime.argument(call, 0)
    if iterable.isNullish { return .object(set) }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(set))
    let adder = try runtime.get(set, runtime.heap.propertyKey("add"), receiver: .object(set))
    guard runtime.heap.isCallable(adder) else {
      throw runtime.makeError(.typeError, "Set.prototype.add is not a function")
    }
    _ = runtime.heap.root(adder)
    try runtime.forEachValue(of: iterable) { runtime, value throws(JSThrow) in
      _ = try runtime.callFunction(adder, this: .object(set), arguments: [value])
    }
    return .object(set)
  }

  /// A new Set with %Set.prototype%, for the set algebra's results.
  mutating func makeSet() -> JSObject {
    makeObject(prototype: currentRealm[.setPrototype], slots: .set)
  }

  /// Set.prototype.add ( value ).
  static func setAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let set = try runtime.thisCollection(call, .set, "Set.prototype.add")
    let value = runtime.argument(call, 0)
    if runtime.entryPosition(set, value) == nil { runtime.appendEntry(set, [value]) }
    return .object(set)
  }

  /// Set.prototype.clear ( ).
  static func setClear(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    runtime.removeAllEntries(try runtime.thisCollection(call, .set, "Set.prototype.clear"))
    return .undefined
  }

  /// Set.prototype.delete ( value ).
  static func setDelete(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let set = try runtime.thisCollection(call, .set, "Set.prototype.delete")
    guard let position = runtime.entryPosition(set, runtime.argument(call, 0)) else {
      return .false
    }
    runtime.removeEntry(set, at: position, width: 1)
    return .true
  }

  /// Set.prototype.forEach ( callback [ , thisArg ] ).
  static func setForEach(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let set = try runtime.thisCollection(call, .set, "Set.prototype.forEach")
    let callback = try runtime.callableArgument(call, 0, "Set.prototype.forEach")
    try runtime.forEachCollectionEntry(set, width: 1, callback, this: runtime.argument(call, 1))
    return .undefined
  }

  /// Set.prototype.has ( value ).
  static func setHas(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let set = try runtime.thisCollection(call, .set, "Set.prototype.has")
    return .boolean(runtime.entryPosition(set, runtime.argument(call, 0)) != nil)
  }

  /// get Set.prototype.size.
  static func setSize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .number(
      Double(runtime.entryCount(try runtime.thisCollection(call, .set, "Set.prototype.size"))))
  }
}
