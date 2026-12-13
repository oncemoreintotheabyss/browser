import JSHeap

/// %AsyncGeneratorFunction% and %AsyncGeneratorFunction.prototype%
/// (ECMA-262 sections 27.4.1 to 27.4.3): the prototype of every async
/// generator function, and the constructor that makes async generator
/// functions from strings.
extension JSRuntime {
  mutating func installAsyncGeneratorFunctionBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.functionPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.asyncGeneratorFunctionPrototype] = prototype
    let constructor = makeBuiltin(
      "AsyncGeneratorFunction", length: 1, realm: context.index,
      prototype: context.realm[.functionConstructor], isConstructor: true,
      Self.asyncGeneratorFunctionConstructor)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    defineReadOnly(prototype, keys.constructor, .object(constructor))
    let generatorPrototype = context.realm[.asyncGeneratorPrototype]
    defineReadOnly(prototype, keys.prototype, .object(generatorPrototype))
    defineToStringTag(prototype, "AsyncGeneratorFunction")
    defineReadOnly(generatorPrototype, keys.constructor, .object(prototype))
  }

  /// AsyncGeneratorFunction ( ...parameterArgs, bodyArg ).
  ///
  /// ECMA-262 section 27.4.1.1: <https://tc39.es/ecma262/#sec-asyncgeneratorfunction>
  static func asyncGeneratorFunctionConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    return try runtime.createDynamicFunction(
      runtime.arguments(call), prefix: "async function*", newTarget: newTarget
    ) { $0[.asyncGeneratorFunctionPrototype] }
  }
}
