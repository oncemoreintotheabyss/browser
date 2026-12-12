import JSHeap

/// %TypedArray%, its prototype's accessors and iterators, and the ten
/// TypedArray constructors (ECMA-262 sections 23.2.1 to 23.2.7). The
/// prototype's other methods are installed by `installTypedArrayMethods`.
extension JSRuntime {
  mutating func installTypedArrayBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.typedArrayPrototype] = prototype
    let constructor = makeBuiltin(
      "TypedArray", length: 0, realm: context.index, prototype: context.realm.functionPrototype,
      isConstructor: true, Self.abstractTypedArrayConstructor)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    defineBuiltinProperty(prototype, keys.constructor, .object(constructor))
    context.realm.intrinsics[.typedArrayConstructor] = constructor
    defineMethod(constructor, "from", 1, context, Self.typedArrayFrom)
    defineMethod(constructor, "of", 0, context, Self.typedArrayOf)
    defineGetter(
      constructor, key: .symbol(symbols.species), name: "[Symbol.species]", context,
      Self.returnThis)
    installTypedArrayAccessors(prototype, context)
    installTypedArrayMethods(prototype, context)
    // BigInt64Array and BigUint64Array are not installed yet.
    for type in TypedArrayElementType.allCases where !type.isBigInt {
      installTypedArrayConstructor(type, &context)
    }
  }

  private mutating func installTypedArrayAccessors(_ prototype: JSObject, _ context: RealmContext) {
    defineGetter(
      prototype, key: heap.propertyKey("buffer"), name: "buffer", context, Self.typedArrayBuffer)
    defineGetter(
      prototype, key: heap.propertyKey("byteLength"), name: "byteLength", context,
      Self.typedArrayByteLength)
    defineGetter(
      prototype, key: heap.propertyKey("byteOffset"), name: "byteOffset", context,
      Self.typedArrayByteOffset)
    defineGetter(prototype, key: keys.length, name: "length", context, Self.typedArrayLength)
    defineGetter(
      prototype, key: .symbol(symbols.toStringTag), name: "[Symbol.toStringTag]", context,
      Self.typedArrayToStringTag)
    defineMethod(prototype, "entries", 0, context, Self.typedArrayIterator(.entries))
    defineMethod(prototype, "keys", 0, context, Self.typedArrayIterator(.keys))
    let values = defineMethod(prototype, "values", 0, context, Self.typedArrayIterator(.values))
    defineBuiltinProperty(prototype, .symbol(symbols.iterator), .object(values))
    let arrayToString = heap.getOwnProperty(context.realm.arrayPrototype, keys.toString)?.value
    defineBuiltinProperty(prototype, keys.toString, arrayToString ?? .undefined)
  }

  /// `Int8Array` and the rest: a constructor whose [[Prototype]] is
  /// %TypedArray%, with BYTES_PER_ELEMENT on it and on its prototype.
  ///
  /// ECMA-262 section 23.2.6: <https://tc39.es/ecma262/#sec-properties-of-the-typedarray-constructors>
  private mutating func installTypedArrayConstructor(
    _ type: TypedArrayElementType,
    _ context: inout RealmContext
  ) {
    let prototype = heap.makeObject(prototype: context.realm[.typedArrayPrototype])
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.typedArrayPrototypeFor(type)] = prototype
    let constructor = defineConstructor(
      Self.typedArrayName(type), 3, prototype: prototype, context,
      data: .number(Double(type.rawValue)), Self.typedArrayConstructor)
    _ = heap.setPrototypeOf(constructor, to: context.realm[.typedArrayConstructor])
    context.realm.intrinsics[.typedArrayConstructorFor(type)] = constructor
    let size = JSValue.number(Double(type.size))
    defineConstant(constructor, "BYTES_PER_ELEMENT", size)
    defineConstant(prototype, "BYTES_PER_ELEMENT", size)
  }

  /// %TypedArray% ( ): always a TypeError.
  ///
  /// ECMA-262 section 23.2.1.1: <https://tc39.es/ecma262/#sec-%typedarray%>
  static func abstractTypedArrayConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    throw runtime.makeError(.typeError, "Abstract class TypedArray not directly constructable")
  }

  /// get %TypedArray%.prototype.buffer.
  ///
  /// ECMA-262 section 23.2.3.2: <https://tc39.es/ecma262/#sec-get-%typedarray%.prototype.buffer>
  static func typedArrayBuffer(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.requireTypedArray(call.this, "get TypedArray.prototype.buffer")
    return runtime.heap.typedArrayView(of: typedArray).map { .object($0.buffer) } ?? .undefined
  }

  /// get %TypedArray%.prototype.byteLength: 0 when out of bounds.
  ///
  /// ECMA-262 section 23.2.3.3: <https://tc39.es/ecma262/#sec-get-%typedarray%.prototype.bytelength>
  static func typedArrayByteLength(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.requireTypedArray(
      call.this, "get TypedArray.prototype.byteLength")
    let length = runtime.heap.typedArrayLength(of: typedArray) ?? 0
    return .number(Double(length * runtime.elementType(of: typedArray).size))
  }

  /// get %TypedArray%.prototype.byteOffset: 0 when out of bounds.
  ///
  /// ECMA-262 section 23.2.3.4: <https://tc39.es/ecma262/#sec-get-%typedarray%.prototype.byteoffset>
  static func typedArrayByteOffset(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.requireTypedArray(
      call.this, "get TypedArray.prototype.byteOffset")
    guard runtime.heap.typedArrayLength(of: typedArray) != nil,
      let view = runtime.heap.typedArrayView(of: typedArray)
    else { return .number(0) }
    return .number(Double(view.byteOffset))
  }

  /// get %TypedArray%.prototype.length: 0 when out of bounds.
  ///
  /// ECMA-262 section 23.2.3.21: <https://tc39.es/ecma262/#sec-get-%typedarray%.prototype.length>
  static func typedArrayLength(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.requireTypedArray(call.this, "get TypedArray.prototype.length")
    return .number(Double(runtime.heap.typedArrayLength(of: typedArray) ?? 0))
  }

  /// get %TypedArray%.prototype [ @@toStringTag ]: the [[TypedArrayName]],
  /// or undefined for anything else.
  ///
  /// ECMA-262 section 23.2.3.38: <https://tc39.es/ecma262/#sec-get-%typedarray%.prototype-@@tostringtag>
  static func typedArrayToStringTag(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let object = call.this.object, let view = runtime.heap.typedArrayView(of: object) else {
      return .undefined
    }
    return .string(runtime.heap.makeString(typedArrayName(view.elementType)))
  }

  /// %TypedArray%.prototype.entries, keys, and values: ValidateTypedArray,
  /// then CreateArrayIterator.
  ///
  /// ECMA-262 section 23.2.3.7: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.entries>
  static func typedArrayIterator(_ kind: ArrayIterationKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let (typedArray, _) = try runtime.validateTypedArray(call.this, "TypedArray iterator")
      let iterator = runtime.makeObject(
        prototype: runtime.currentRealm.arrayIteratorPrototype, slots: .arrayIterator,
        values: [.object(typedArray), .number(0), .number(Double(kind.rawValue))])
      return .object(iterator)
    }
  }
}
