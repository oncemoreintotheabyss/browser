import JSHeap

/// Array.prototype's iterator methods, @@unscopables, and
/// %ArrayIteratorPrototype% (ECMA-262 sections 23.1.3.17, 23.1.3.38, and
/// 23.1.5).
extension JSRuntime {
  /// What an Array Iterator produces.
  enum ArrayIterationKind: Int {
    case keys
    case values
    case entries
  }

  mutating func installArrayIterators(_ context: inout RealmContext) {
    let prototype = context.realm.arrayPrototype
    defineMethod(prototype, "entries", 0, context, Self.arrayIterator(.entries))
    defineMethod(prototype, "keys", 0, context, Self.arrayIterator(.keys))
    let values = defineMethod(prototype, "values", 0, context, Self.arrayIterator(.values))
    defineBuiltinProperty(prototype, .symbol(symbols.iterator), .object(values))
    context.realm.arrayValues = values
    _ = heap.makePersistentRoot(.object(values))
    let iteratorPrototype = context.realm.arrayIteratorPrototype
    let next = defineMethod(iteratorPrototype, "next", 0, context, Self.arrayIteratorNext)
    context.realm.intrinsics[.arrayIteratorNext] = next
    defineToStringTag(iteratorPrototype, "Array Iterator")
  }

  /// Array.prototype.entries, keys, and values: CreateArrayIterator.
  ///
  /// ECMA-262 section 23.1.5.1: <https://tc39.es/ecma262/#sec-createarrayiterator>
  static func arrayIterator(_ kind: ArrayIterationKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let object = try runtime.toObject(call.this)
      let iterator = runtime.makeObject(
        prototype: runtime.currentRealm.arrayIteratorPrototype, slots: .arrayIterator,
        values: [.object(object), .number(0), .number(Double(kind.rawValue))])
      return .object(iterator)
    }
  }

  /// %ArrayIteratorPrototype%.next ( ).
  ///
  /// ECMA-262 section 23.1.5.2.1: <https://tc39.es/ecma262/#sec-%arrayiteratorprototype%.next>
  static func arrayIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let iterator = call.this.object, runtime.hasSlots(call.this, .arrayIterator),
      let slots = runtime.heap.internalSlots(of: iterator)
    else {
      throw runtime.makeError(.typeError, "Array Iterator next called on an incompatible receiver")
    }
    guard let object = slots.values[0].object else {
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    let index = Int(slots.values[1].number ?? 0)
    let kind = ArrayIterationKind(rawValue: Int(slots.values[2].number ?? 1)) ?? .values
    guard index < (try runtime.iteratedLength(object)) else {
      runtime.heap.withInternalSlots(of: iterator) { $0.values[0] = .undefined }
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    runtime.heap.withInternalSlots(of: iterator) { $0.values[1] = .number(Double(index + 1)) }
    let key = JSValue.number(Double(index))
    let value: JSValue
    switch kind {
    case .keys: value = key
    case .values: value = try runtime.element(object, index)
    case .entries: value = try runtime.arrayFromList([key, runtime.element(object, index)])
    }
    return .object(runtime.iteratorResult(value, done: false))
  }

  /// The length an Array Iterator stops at: a typed array's, which must
  /// not be out of bounds, or LengthOfArrayLike.
  private mutating func iteratedLength(_ object: JSObject) throws(JSThrow) -> Int {
    guard heap.typedArrayView(of: object) != nil else { return try lengthOfArrayLike(object) }
    guard let length = heap.typedArrayLength(of: object) else {
      throw makeError(.typeError, "Cannot iterate a detached or out-of-bounds typed array")
    }
    return length
  }

  /// Array.prototype [ @@unscopables ]: a null-prototype object naming the
  /// methods `with` statements must not see.
  ///
  /// ECMA-262 section 23.1.3.41: <https://tc39.es/ecma262/#sec-array.prototype-@@unscopables>
  mutating func installArrayUnscopables(_ prototype: JSObject) {
    let list = heap.makeObject(prototype: nil)
    for name in [
      "at", "copyWithin", "entries", "fill", "find", "findIndex", "findLast", "findLastIndex",
      "flat", "flatMap", "includes", "keys", "toReversed", "toSorted", "toSpliced", "values",
    ] {
      _ = try? heap.createDataProperty(list, heap.propertyKey(name), .true)
    }
    _ = try? heap.defineOwnProperty(
      prototype, .symbol(symbols.unscopables),
      .data(.object(list), writable: false, enumerable: false, configurable: true))
  }
}
