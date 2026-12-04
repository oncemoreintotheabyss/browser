import JSHeap

/// What an embedder (a shell, a test harness, Bindings) uses to add host
/// objects and functions to a realm.
extension JSRuntime {
  /// Makes a new realm with its own intrinsics and global object, and
  /// returns its number. Its realms are never freed.
  public mutating func addRealm() -> Int {
    realms.append(makeRealm())
    return realms.count - 1
  }

  /// The realm's global object.
  public func globalObject(realm: Int = 0) -> JSObject {
    realms[realm].globalObject
  }

  /// A new ordinary object whose prototype is the realm's
  /// %Object.prototype%.
  public mutating func makePlainObject(realm: Int = 0) -> JSObject {
    heap.makeObject(prototype: realms[realm].objectPrototype)
  }

  /// Defines a host function as a method of `object`: writable,
  /// configurable, not enumerable, like a built-in.
  @discardableResult
  public mutating func defineFunction(
    _ name: String,
    length: Int,
    on object: JSObject,
    realm: Int = 0,
    _ body: @escaping HostFunction
  ) -> JSObject {
    let context = RealmContext(realm: realms[realm], index: UInt32(realm))
    return defineMethod(object, name, length, context, body)
  }

  /// Defines a data property of `object` the way built-ins are.
  public mutating func defineProperty(_ name: String, _ value: JSValue, on object: JSObject) {
    defineBuiltinProperty(object, heap.propertyKey(name), value)
  }

  /// ToString, for an embedder: the string a value converts to, which may
  /// run user code (`toString` methods).
  public mutating func string(of value: JSValue) throws(JSThrow) -> String {
    heap.repairedSwiftString(of: try toString(value))
  }

  /// A property of an object or primitive, as GetValue would read it; may
  /// run a getter.
  public mutating func property(_ name: String, of value: JSValue) throws(JSThrow) -> JSValue {
    try getValue(value, heap.propertyKey(name))
  }
}
