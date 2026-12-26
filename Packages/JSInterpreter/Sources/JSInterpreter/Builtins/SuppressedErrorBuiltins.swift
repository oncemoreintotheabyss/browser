import JSHeap

/// SuppressedError objects (ECMA-262 section 20.5.8).
extension JSRuntime {
  mutating func installSuppressedError(_ error: JSObject, _ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.errorPrototypes[.error])
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.suppressedErrorPrototype] = prototype
    let constructor = defineConstructor(
      "SuppressedError", 3, prototype: prototype, context, Self.suppressedErrorConstructor)
    _ = heap.setPrototypeOf(constructor, to: error)
    defineBuiltinProperty(prototype, keys.name, .string(heap.makeString("SuppressedError")))
    defineBuiltinProperty(prototype, keys.message, .string(heap.makeString("")))
  }

  /// SuppressedError ( error, suppressed, message ).
  ///
  /// ECMA-262 section 20.5.8.1.1: <https://tc39.es/ecma262/#sec-suppressederror>
  static func suppressedErrorConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0[.suppressedErrorPrototype] }
    let error = runtime.makeObject(prototype: prototype, slots: .errorData)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(error))
    try runtime.installErrorMessageAndCause(
      error, message: runtime.argument(call, 2), options: .undefined)
    runtime.defineSuppressedErrorFields(
      error, error: runtime.argument(call, 0), suppressed: runtime.argument(call, 1))
    return .object(error)
  }

  /// A new SuppressedError of the running realm, as DisposeResources makes
  /// one: no message.
  mutating func makeSuppressedError(error: JSValue, suppressed: JSValue) -> JSValue {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(error)
    _ = heap.root(suppressed)
    let object = makeErrorObject(
      prototype: currentRealm[.suppressedErrorPrototype], isMadeByConstructor: false)
    _ = heap.root(.object(object))
    defineSuppressedErrorFields(object, error: error, suppressed: suppressed)
    return .object(object)
  }

  private mutating func defineSuppressedErrorFields(
    _ object: JSObject,
    error: JSValue,
    suppressed: JSValue
  ) {
    defineBuiltinProperty(object, heap.propertyKey("error"), error)
    defineBuiltinProperty(object, heap.propertyKey("suppressed"), suppressed)
  }
}
