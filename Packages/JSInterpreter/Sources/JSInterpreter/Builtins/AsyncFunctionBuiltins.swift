import JSHeap

/// %AsyncFunction% and %AsyncFunction.prototype% (ECMA-262 sections 27.7.1
/// to 27.7.3): the prototype of every async function, and the constructor
/// that makes async functions from strings.
extension JSRuntime {
  mutating func installAsyncFunctionBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.functionPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.asyncFunctionPrototype] = prototype
    let constructor = makeBuiltin(
      "AsyncFunction", length: 1, realm: context.index,
      prototype: context.realm[.functionConstructor], isConstructor: true,
      Self.asyncFunctionConstructor)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    _ = try? heap.defineOwnProperty(
      prototype, keys.constructor,
      .data(.object(constructor), writable: false, enumerable: false, configurable: true))
    defineToStringTag(prototype, "AsyncFunction")
  }

  /// AsyncFunction ( ...parameterArgs, bodyArg ).
  ///
  /// ECMA-262 section 27.7.1.1: <https://tc39.es/ecma262/#sec-async-function-constructor-arguments>
  static func asyncFunctionConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    return try runtime.createDynamicFunction(
      runtime.arguments(call), prefix: "async function", newTarget: newTarget
    ) { $0[.asyncFunctionPrototype] }
  }
}
