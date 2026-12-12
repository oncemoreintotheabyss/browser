import JSHeap

/// %GeneratorFunction% and %GeneratorFunction.prototype% (ECMA-262
/// sections 27.3.1 to 27.3.3): the prototype of every generator function,
/// and the constructor that makes generator functions from strings.
extension JSRuntime {
  mutating func installGeneratorFunctionBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.functionPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.generatorFunctionPrototype] = prototype
    let constructor = makeBuiltin(
      "GeneratorFunction", length: 1, realm: context.index,
      prototype: context.realm[.functionConstructor], isConstructor: true,
      Self.generatorFunctionConstructor)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    defineReadOnly(prototype, keys.constructor, .object(constructor))
    defineReadOnly(prototype, keys.prototype, .object(context.realm.generatorPrototype))
    defineToStringTag(prototype, "GeneratorFunction")
    defineReadOnly(context.realm.generatorPrototype, keys.constructor, .object(prototype))
  }

  /// A property that is neither writable nor enumerable, but configurable.
  private mutating func defineReadOnly(_ object: JSObject, _ key: PropertyKey, _ value: JSValue) {
    _ = try? heap.defineOwnProperty(
      object, key, .data(value, writable: false, enumerable: false, configurable: true))
  }

  /// GeneratorFunction ( ...parameterArgs, bodyArg ).
  ///
  /// ECMA-262 section 27.3.1.1: <https://tc39.es/ecma262/#sec-generatorfunction>
  static func generatorFunctionConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    return try runtime.createDynamicFunction(
      runtime.arguments(call), prefix: "function*", newTarget: newTarget
    ) { $0[.generatorFunctionPrototype] }
  }
}
