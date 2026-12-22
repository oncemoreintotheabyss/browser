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
    defineErrorStackAccessor(errorPrototype, context)
    defineMethod(error, "isError", 1, context, Self.errorIsError)
    for kind in ErrorKind.allCases where kind != .error {
      let prototype = heap.makeObject(prototype: errorPrototype)
      _ = heap.makePersistentRoot(.object(prototype))
      context.realm.errorPrototypes[kind] = prototype
      defineErrorConstructor(kind, prototype, error, context)
    }
    installAggregateError(error, &context)
    installSuppressedError(error, &context)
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
    let prototype = try runtime.prototype(from: newTarget) {
      $0.errorPrototypes[kind] ?? $0.objectPrototype
    }
    let error = runtime.makeObject(prototype: prototype, slots: .errorData)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(error))
    try runtime.installErrorMessageAndCause(
      error, message: runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(error)
  }

  /// The message and InstallErrorCause steps every error constructor
  /// shares.
  ///
  /// ECMA-262 section 20.5.8.1: <https://tc39.es/ecma262/#sec-installerrorcause>
  mutating func installErrorMessageAndCause(_ error: JSObject, message: JSValue, options: JSValue)
    throws(JSThrow)
  {
    if !message.isUndefined {
      let text = try toString(message)
      defineBuiltinProperty(error, keys.message, .string(text))
    }
    let cause = heap.propertyKey("cause")
    if let optionsObject = options.object, try hasProperty(optionsObject, cause) {
      let value = try get(optionsObject, cause, receiver: options)
      defineBuiltinProperty(error, cause, value)
    }
  }

  /// Error.isError ( arg ).
  static func errorIsError(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    .boolean(runtime.hasSlots(runtime.argument(call, 0), .errorData))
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
