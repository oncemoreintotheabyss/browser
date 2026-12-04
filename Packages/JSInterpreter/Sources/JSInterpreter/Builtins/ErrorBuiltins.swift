import JSHeap

/// Error and the NativeError constructors (ECMA-262 section 20.5).
extension JSRuntime {
  mutating func installErrorBuiltins(_ context: inout RealmContext) {
    let errorPrototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(errorPrototype))
    context.realm.errorPrototypes[.error] = errorPrototype
    let error = defineErrorConstructor(
      .error, errorPrototype, context.realm.functionPrototype, context)
    defineMethod(errorPrototype, "toString", 0, context, Self.errorToString)
    for kind in ErrorKind.allCases where kind != .error {
      let prototype = heap.makeObject(prototype: errorPrototype)
      _ = heap.makePersistentRoot(.object(prototype))
      context.realm.errorPrototypes[kind] = prototype
      defineErrorConstructor(kind, prototype, error, context)
    }
  }

  /// The constructor keeps its kind's position in `ErrorKind.allCases` as
  /// its host data.
  @discardableResult
  private mutating func defineErrorConstructor(
    _ kind: ErrorKind,
    _ prototype: JSObject,
    _ constructorPrototype: JSObject,
    _ context: RealmContext
  ) -> JSObject {
    let position = ErrorKind.allCases.firstIndex(of: kind) ?? 0
    let constructor = defineConstructor(
      kind.rawValue, 1, prototype: prototype, context, data: .number(Double(position)),
      Self.constructError)
    _ = heap.setPrototypeOf(constructor, to: constructorPrototype)
    defineBuiltinProperty(prototype, keys.name, .string(heap.makeString(kind.rawValue)))
    defineBuiltinProperty(prototype, keys.message, .string(heap.makeString("")))
    return constructor
  }

  /// NativeError ( message [ , options ] ), and Error: the same with or
  /// without `new`.
  ///
  /// ECMA-262 section 20.5.6.1.1: <https://tc39.es/ecma262/#sec-nativeerror>
  static func constructError(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let kind = ErrorKind.allCases[Int(call.data.number ?? 0)]
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let realm = runtime.currentRealm
    var prototype = realm.errorPrototypes[kind] ?? realm.objectPrototype
    if let target = newTarget.object,
      let found = try runtime.get(target, runtime.keys.prototype, receiver: newTarget).object
    {
      prototype = found
    }
    let error = runtime.heap.makeObject(prototype: prototype)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(error))
    let message = runtime.argument(call, 0)
    if !message.isUndefined {
      let text = try runtime.toString(message)
      runtime.defineBuiltinProperty(error, runtime.keys.message, .string(text))
    }
    let options = runtime.argument(call, 1)
    let cause = runtime.heap.propertyKey("cause")
    if let optionsObject = options.object, runtime.heap.hasProperty(optionsObject, cause) {
      let value = try runtime.get(optionsObject, cause, receiver: options)
      runtime.defineBuiltinProperty(error, cause, value)
    }
    return .object(error)
  }

  /// Error.prototype.toString ( ).
  ///
  /// ECMA-262 section 20.5.3.4: <https://tc39.es/ecma262/#sec-error.prototype.tostring>
  static func errorToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let object = try runtime.thisObject(call, "Error.prototype.toString")
    let nameValue = try runtime.get(object, runtime.keys.name, receiver: call.this)
    let name: [UInt16] =
      nameValue.isUndefined
      ? Array("Error".utf16) : Array(runtime.heap.codeUnits(of: try runtime.toString(nameValue)))
    let messageValue = try runtime.get(object, runtime.keys.message, receiver: call.this)
    let message: [UInt16] =
      messageValue.isUndefined
      ? [] : Array(runtime.heap.codeUnits(of: try runtime.toString(messageValue)))
    if name.isEmpty { return .string(runtime.heap.makeString(message)) }
    if message.isEmpty { return .string(runtime.heap.makeString(name)) }
    return .string(runtime.heap.makeString(name + Array(": ".utf16) + message))
  }
}
