import JSHeap

/// The Iterator constructor and the accessors of %Iterator.prototype%
/// (ECMA-262 section 27.1.3).
extension JSRuntime {
  mutating func installIteratorBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.iteratorPrototype
    let iterator = defineConstructor(
      "Iterator", 0, prototype: prototype, context, Self.iteratorConstructor)
    defineIgnoringPrototypeAccessor(
      prototype, keys.constructor, name: "constructor", value: .object(iterator), context)
    defineIgnoringPrototypeAccessor(
      prototype, .symbol(symbols.toStringTag), name: "[Symbol.toStringTag]",
      value: .string(heap.makeString("Iterator")), context)
    defineMethod(iterator, "concat", 0, context, Self.iteratorConcat)
    defineMethod(prototype, symbol: symbols.dispose, 0, context, Self.iteratorDispose)
    installIteratorFrom(iterator, &context)
    installIteratorZip(iterator, context)
    installIteratorHelperPrototype(&context)
    installIteratorHelperMethods(prototype, context)
    installIteratorReductions(prototype, context)
    installIteratorIncludesJoin(prototype, context)
    installIteratorChunking(prototype, context)
  }

  /// Iterator ( ): only for subclasses, so a TypeError when NewTarget is
  /// undefined or Iterator itself.
  ///
  /// ECMA-262 section 27.1.3.1: <https://tc39.es/ecma262/#sec-iterator-constructor>
  static func iteratorConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined || call.newTarget == call.callee {
      throw runtime.makeError(.typeError, "Iterator cannot be constructed directly")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0.iteratorPrototype }
    return .object(runtime.heap.makeObject(prototype: prototype))
  }

  /// %Iterator.prototype% [ @@dispose ] ( ): calls `return` if there is
  /// one.
  ///
  /// Proposal: <https://tc39.es/proposal-explicit-resource-management/#sec-%iteratorprototype%-@@dispose>
  static func iteratorDispose(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = try runtime.getMethod(call.this, runtime.keys.returnKey)
    if !method.isUndefined { _ = try runtime.callFunction(method, this: call.this, arguments: []) }
    return .undefined
  }

  /// Defines the accessor pair %Iterator.prototype% has for `constructor`
  /// and @@toStringTag: the getter returns `value`, and the setter is
  /// SetterThatIgnoresPrototypeProperties with `object` as the home.
  private mutating func defineIgnoringPrototypeAccessor(
    _ object: JSObject,
    _ key: PropertyKey,
    name: String,
    value: JSValue,
    _ context: RealmContext
  ) {
    let getter = makeBuiltin(
      "get \(name)", length: 0, realm: context.index, prototype: context.realm.functionPrototype,
      data: value, Self.returnData)
    let setter = makeBuiltin(
      "set \(name)", length: 1, realm: context.index, prototype: context.realm.functionPrototype,
      data: .object(object), Self.ignoringPrototypeSetter(key))
    _ = try? heap.defineOwnProperty(
      object, key,
      PropertyDescriptor(
        getter: .object(getter), setter: .object(setter), enumerable: false, configurable: true))
  }

  /// A built-in that returns the value it was made with.
  static func returnData(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    call.data
  }

  /// SetterThatIgnoresPrototypeProperties ( thisValue, home, p, v ), with
  /// the home object in the setter's data.
  ///
  /// ECMA-262 section 27.1.3.2.1.1: <https://tc39.es/ecma262/#sec-SetterThatIgnoresPrototypeProperties>
  static func ignoringPrototypeSetter(_ key: PropertyKey) -> HostFunction {
    { runtime, call throws(JSThrow) in
      guard let object = call.this.object else {
        throw runtime.makeError(.typeError, "Setter called on a value that is not an object")
      }
      if call.this == call.data {
        throw runtime.makeError(
          .typeError,
          "Cannot assign to '\(runtime.keyDescription(key))' of the object that defines it")
      }
      let value = runtime.argument(call, 0)
      if try runtime.getOwnProperty(object, key) == nil {
        try runtime.createDataPropertyOrThrow(object, key, value)
      } else {
        try runtime.setOrThrow(object, key, value)
      }
      return .undefined
    }
  }
}
