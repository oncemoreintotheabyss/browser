import JSHeap

/// AggregateError objects (ECMA-262 section 20.5.7).
extension JSRuntime {
  mutating func installAggregateError(_ error: JSObject, _ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.errorPrototypes[.error])
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.aggregateErrorPrototype = prototype
    let constructor = defineConstructor(
      "AggregateError", 2, prototype: prototype, context, Self.aggregateErrorConstructor)
    _ = heap.setPrototypeOf(constructor, to: error)
    defineBuiltinProperty(prototype, keys.name, .string(heap.makeString("AggregateError")))
    defineBuiltinProperty(prototype, keys.message, .string(heap.makeString("")))
  }

  /// AggregateError ( errors, message [ , options ] ).
  ///
  /// ECMA-262 section 20.5.7.1.1: <https://tc39.es/ecma262/#sec-aggregate-error>
  static func aggregateErrorConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0.aggregateErrorPrototype }
    let error = runtime.makeObject(prototype: prototype, slots: .errorData)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(error))
    try runtime.installErrorMessageAndCause(
      error, message: runtime.argument(call, 1), options: runtime.argument(call, 2))
    let errors = try runtime.iterateToList(runtime.argument(call, 0))
    let array = try runtime.makeArray(errors, prototype: runtime.currentRealm.arrayPrototype)
    runtime.defineBuiltinProperty(error, runtime.heap.propertyKey("errors"), .object(array))
    return .object(error)
  }
}
