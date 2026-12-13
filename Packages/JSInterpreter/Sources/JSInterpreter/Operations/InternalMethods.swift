import JSHeap

/// The essential internal methods of ECMA-262 section 6.1.7.2, for any
/// object a script can hand the engine. Built-ins and the run loop call
/// these rather than the heap's, which never run user code, so an exotic
/// object whose internal methods do run it (a proxy) has one place to go.
/// `get` and `set` are in `Properties.swift` and `ObjectOperations.swift`,
/// `defineOwnProperty` beside them.
extension JSRuntime {
  /// [[GetPrototypeOf]] ( ).
  mutating func getPrototypeOf(_ object: JSObject) throws(JSThrow) -> JSObject? {
    heap.getPrototypeOf(object)
  }

  /// [[SetPrototypeOf]] ( V ).
  mutating func setPrototypeOf(_ object: JSObject, to prototype: JSObject?) throws(JSThrow)
    -> Bool
  {
    heap.setPrototypeOf(object, to: prototype)
  }

  /// [[IsExtensible]] ( ).
  mutating func isExtensible(_ object: JSObject) throws(JSThrow) -> Bool {
    heap.isExtensible(object)
  }

  /// [[PreventExtensions]] ( ).
  mutating func preventExtensions(_ object: JSObject) throws(JSThrow) -> Bool {
    heap.preventExtensions(object)
  }

  /// [[GetOwnProperty]] ( P ).
  mutating func getOwnProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow)
    -> PropertyDescriptor?
  {
    heap.getOwnProperty(object, key)
  }

  /// [[HasProperty]] ( P ).
  mutating func hasProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    heap.hasProperty(object, key)
  }

  /// [[Delete]] ( P ).
  mutating func delete(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    heap.delete(object, key)
  }

  /// [[OwnPropertyKeys]] ( ).
  mutating func ownPropertyKeys(_ object: JSObject) throws(JSThrow) -> [PropertyKey] {
    heap.ownPropertyKeys(object)
  }

  /// IsArray ( argument ).
  ///
  /// ECMA-262 section 7.2.2: <https://tc39.es/ecma262/#sec-isarray>
  mutating func isArray(_ value: JSValue) throws(JSThrow) -> Bool {
    guard let object = value.object else { return false }
    return heap.isArray(object)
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
