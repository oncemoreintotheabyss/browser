import JSHeap

/// The essential internal methods of ECMA-262 section 6.1.7.2, for any
/// object a script can hand the engine. Built-ins and the run loop call
/// these rather than the heap's, which never run user code: a proxy's run
/// its traps (`Proxy*.swift`), and every other object's are the heap's.
/// `get` and `set` are in `Properties.swift` and `ObjectOperations.swift`,
/// `defineOwnProperty` beside them.
extension JSRuntime {
  /// [[GetPrototypeOf]] ( ).
  mutating func getPrototypeOf(_ object: JSObject) throws(JSThrow) -> JSObject? {
    if heap.isProxy(object) { return try proxyGetPrototypeOf(object) }
    return heap.getPrototypeOf(object)
  }

  /// [[SetPrototypeOf]] ( V ).
  mutating func setPrototypeOf(_ object: JSObject, to prototype: JSObject?) throws(JSThrow)
    -> Bool
  {
    if heap.isProxy(object) { return try proxySetPrototypeOf(object, to: prototype) }
    // %Object.prototype% is an immutable prototype exotic object, whose
    // [[SetPrototypeOf]] is SetImmutablePrototype (ECMA-262 section 10.4.7).
    if realms.contains(where: { $0.objectPrototype == object }) {
      return prototype == heap.getPrototypeOf(object)
    }
    return heap.setPrototypeOf(object, to: prototype)
  }

  /// [[IsExtensible]] ( ).
  mutating func isExtensible(_ object: JSObject) throws(JSThrow) -> Bool {
    if heap.isProxy(object) { return try proxyIsExtensible(object) }
    return heap.isExtensible(object)
  }

  /// [[PreventExtensions]] ( ).
  mutating func preventExtensions(_ object: JSObject) throws(JSThrow) -> Bool {
    if heap.isProxy(object) { return try proxyPreventExtensions(object) }
    return heap.preventExtensions(object)
  }

  /// [[GetOwnProperty]] ( P ).
  mutating func getOwnProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow)
    -> PropertyDescriptor?
  {
    if heap.isProxy(object) { return try proxyGetOwnProperty(object, key) }
    return heap.getOwnProperty(object, key)
  }

  /// [[HasProperty]] ( P ), continued at a proxy if the heap's walk meets
  /// one.
  mutating func hasProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    switch heap.hasProperty(object, key) {
    case .completed(let found): return found
    case .proxy(let proxy): return try proxyHasProperty(proxy, key)
    }
  }

  /// [[Delete]] ( P ).
  mutating func delete(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    if heap.isProxy(object) { return try proxyDelete(object, key) }
    return heap.delete(object, key)
  }

  /// [[OwnPropertyKeys]] ( ).
  mutating func ownPropertyKeys(_ object: JSObject) throws(JSThrow) -> [PropertyKey] {
    if heap.isProxy(object) { return try proxyOwnPropertyKeys(object) }
    return heap.ownPropertyKeys(object)
  }

  /// IsArray ( argument ): an Array exotic object, or a proxy of one, which
  /// a revoked proxy cannot say.
  ///
  /// ECMA-262 section 7.2.2: <https://tc39.es/ecma262/#sec-isarray>
  mutating func isArray(_ value: JSValue) throws(JSThrow) -> Bool {
    var current = value.object
    while let object = current, heap.isProxy(object) {
      guard let target = heap.proxySlots(of: object)?.target else {
        throw makeError(.typeError, "Cannot perform 'IsArray' on a proxy that has been revoked")
      }
      current = target
    }
    return current.map { heap.isArray($0) } ?? false
  }

  /// Whether the object has an own enumerable property for the key: the
  /// test EnumerableOwnProperties and CopyDataProperties make of each key.
  mutating func isEnumerableOwnProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow)
    -> Bool
  {
    try getOwnProperty(object, key)?.enumerable == true
  }

  /// EnumerableOwnProperties ( O, key ): the String keys of the object's
  /// own enumerable properties, every key asked for first.
  ///
  /// ECMA-262 section 7.3.23: <https://tc39.es/ecma262/#sec-enumerableownproperties>
  mutating func enumerableOwnStringKeys(_ object: JSObject) throws(JSThrow) -> [PropertyKey] {
    var keys: [PropertyKey] = []
    for key in try ownPropertyKeys(object) where key.symbol == nil {
      if try isEnumerableOwnProperty(object, key) { keys.append(key) }
    }
    return keys
  }
}
