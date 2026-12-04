import JSHeap

/// %IteratorPrototype% and %GeneratorPrototype% (ECMA-262 sections 27.1.2
/// and 27.5.1).
extension JSRuntime {
  mutating func installGeneratorBuiltins(_ context: inout RealmContext) {
    let iterator = defineMethod(
      context.realm.iteratorPrototype, "[Symbol.iterator]", 0, context, Self.returnThis)
    _ = heap.delete(context.realm.iteratorPrototype, heap.propertyKey("[Symbol.iterator]"))
    defineBuiltinProperty(
      context.realm.iteratorPrototype, .symbol(symbols.iterator), .object(iterator))
    let prototype = context.realm.generatorPrototype
    defineMethod(prototype, "next", 1, context, Self.generatorNext)
    defineMethod(prototype, "return", 1, context, Self.generatorReturn)
    defineMethod(prototype, "throw", 1, context, Self.generatorThrow)
    _ = try? heap.defineOwnProperty(
      prototype, .symbol(symbols.toStringTag),
      .data(
        .string(heap.makeString("Generator")), writable: false, enumerable: false,
        configurable: true))
  }

  /// %IteratorPrototype% [ @@iterator ] ( ).
  static func returnThis(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    call.this
  }

  static func generatorNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    try runtime.resume(call.this, with: .next, runtime.argument(call, 0))
  }

  static func generatorReturn(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.resume(call.this, with: .return, runtime.argument(call, 0))
  }

  static func generatorThrow(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.resume(call.this, with: .throw, runtime.argument(call, 0))
  }
}
