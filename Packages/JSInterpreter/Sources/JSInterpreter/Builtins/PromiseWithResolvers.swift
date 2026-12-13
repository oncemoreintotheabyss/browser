import JSHeap

/// Promise.withResolvers (ECMA-262 section 27.2.4.9).
extension JSRuntime {
  /// Promise.withResolvers ( ): a new promise of `C` with its resolving
  /// functions, as an object's `promise`, `resolve`, and `reject`.
  ///
  /// ECMA-262 section 27.2.4.9: <https://tc39.es/ecma262/#sec-promise.withResolvers>
  static func promiseWithResolvers(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let capability = try runtime.newPromiseCapability(call.this)
    let object = JSValue.object(
      runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype))
    try runtime.defineField(object, runtime.heap.propertyKey("promise"), capability.promise)
    try runtime.defineField(object, runtime.heap.propertyKey("resolve"), capability.resolve)
    try runtime.defineField(object, runtime.heap.propertyKey("reject"), capability.reject)
    return object
  }
}
