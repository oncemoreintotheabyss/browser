import JSHeap

/// The realm being built and its number, for installing built-ins.
struct RealmContext {
  var realm: Realm
  let index: UInt32
}

/// Helpers for installing built-ins into a realm. Each built-in is a static
/// function of the `HostFunction` type, so installing one is one line.
extension JSRuntime {
  /// Defines a built-in method: a function property that is writable and
  /// configurable but not enumerable.
  @discardableResult
  mutating func defineMethod(
    _ object: JSObject,
    _ name: String,
    _ length: Int,
    _ context: RealmContext,
    _ body: @escaping HostFunction
  ) -> JSObject {
    let function = makeBuiltin(
      name, length: length, realm: context.index, prototype: context.realm.functionPrototype, body)
    defineBuiltinProperty(object, heap.propertyKey(name), .object(function))
    return function
  }

  /// Defines a global constructor and links it with its prototype object
  /// both ways.
  @discardableResult
  mutating func defineConstructor(
    _ name: String,
    _ length: Int,
    prototype: JSObject,
    _ context: RealmContext,
    data: JSValue = .undefined,
    _ body: @escaping HostFunction
  ) -> JSObject {
    let constructor = makeBuiltin(
      name, length: length, realm: context.index, prototype: context.realm.functionPrototype,
      isConstructor: true, data: data, body)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    defineBuiltinProperty(prototype, keys.constructor, .object(constructor))
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey(name), .object(constructor))
    return constructor
  }

  /// Defines a read-only, non-configurable value property.
  mutating func defineConstant(_ object: JSObject, _ name: String, _ value: JSValue) {
    _ = try? heap.defineOwnProperty(
      object, heap.propertyKey(name),
      .data(value, writable: false, enumerable: false, configurable: false))
  }

  /// The object a method was called on, or a TypeError.
  mutating func thisObject(_ call: HostCall, _ method: String) throws(JSThrow) -> JSObject {
    guard let object = call.this.object else {
      throw makeError(.typeError, "\(method) called on a value that is not an object")
    }
    return object
  }
}
