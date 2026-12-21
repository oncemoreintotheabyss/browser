import JSBytecode
import JSHeap

/// Object and array literals, and the objects the engine makes for
/// functions: the rest array and the arguments object.
extension JSRuntime {
  mutating func makeArray(_ state: ExecutionState) -> JSObject {
    (try? heap.makeArray(prototype: realm(state).arrayPrototype))
      ?? heap.makeObject(prototype: nil)
  }

  /// CreateArrayFromList ( elements ).
  ///
  /// ECMA-262 section 7.3.17: <https://tc39.es/ecma262/#sec-createarrayfromlist>
  mutating func makeArray(_ elements: [JSValue], prototype: JSObject) throws(JSThrow) -> JSObject {
    let array: JSObject
    do {
      array = try heap.makeArray(prototype: prototype)
      for (index, element) in elements.enumerated() {
        try heap.createDataProperty(array, .index(UInt32(index)), element)
      }
    } catch {
      throw objectOperationError(error)
    }
    return array
  }

  /// CreateDataPropertyOrThrow.
  mutating func defineField(_ object: JSValue, _ key: PropertyKey, _ value: JSValue) throws(JSThrow)
  {
    guard let target = object.object else { return }
    try createDataPropertyOrThrow(target, key, value)
  }

  /// A getter or setter of an object literal (MethodDefinition's
  /// PropertyDefinitionEvaluation): enumerable and configurable.
  mutating func defineAccessor(
    _ object: JSValue,
    _ keyValue: JSValue,
    getter: JSValue? = nil,
    setter: JSValue? = nil
  ) throws(JSThrow) {
    guard let target = object.object else { return }
    let key = try toPropertyKey(keyValue)
    let descriptor = PropertyDescriptor(
      getter: getter, setter: setter, enumerable: true, configurable: true)
    do {
      try heap.defineOwnProperty(target, key, descriptor)
    } catch {
      throw objectOperationError(error)
    }
  }

  /// `__proto__: value` in an object literal sets the prototype if the
  /// value is an object or null, and is ignored otherwise (B.3.1).
  mutating func setPrototypeFromLiteral(_ object: JSValue, _ prototype: JSValue) {
    guard let target = object.object, prototype.isObject || prototype.isNull else { return }
    _ = heap.setPrototypeOf(target, to: prototype.object)
  }

  /// CopyDataProperties ( target, source, excludedItems ), the excluded keys
  /// in registers.
  ///
  /// ECMA-262 section 7.3.25: <https://tc39.es/ecma262/#sec-copydataproperties>
  mutating func copyDataProperties(
    _ target: JSValue,
    from source: JSValue,
    excluding first: Register,
    _ count: UInt16,
    _ state: ExecutionState
  ) throws(JSThrow) {
    guard let targetObject = target.object, !source.isNullish else { return }
    var excluded: Set<PropertyKey> = []
    for offset in 0..<Int(count) {
      excluded.insert(try toPropertyKey(value(first.advanced(by: offset), state)))
    }
    let sourceObject = try toObject(source)
    for key in try ownPropertyKeys(sourceObject) where !excluded.contains(key) {
      guard try isEnumerableOwnProperty(sourceObject, key) else { continue }
      let value = try get(sourceObject, key, receiver: .object(sourceObject))
      try defineField(.object(targetObject), key, value)
    }
  }

  mutating func appendElement(_ array: JSValue, _ element: JSValue) throws(JSThrow) {
    guard let object = array.object else { return }
    try defineField(array, .index(heap.length(ofArray: object)), element)
  }

  mutating func appendHole(_ array: JSValue) throws(JSThrow) {
    guard let object = array.object else { return }
    let length = Double(heap.length(ofArray: object) + 1)
    do {
      try heap.set(object, keys.length, .number(length))
    } catch {
      throw objectOperationError(error)
    }
  }

  /// `...iterable` in an array literal or an argument list.
  mutating func appendSpread(_ array: JSValue, _ iterable: JSValue) throws(JSThrow) {
    for element in try iterateToList(iterable) { try appendElement(array, element) }
  }

  /// CreateUnmappedArgumentsObject, or CreateMappedArgumentsObject with an
  /// empty [[ParameterMap]], which the code's `mapArgument` instructions
  /// fill once the parameters are in their environment slots.
  ///
  /// ECMA-262 sections 10.4.4.6 and 10.4.4.7:
  /// <https://tc39.es/ecma262/#sec-createunmappedargumentsobject>
  mutating func makeArgumentsObject(
    _ values: [JSValue],
    callee: JSValue,
    isMapped: Bool,
    realm: Realm
  ) throws(JSThrow) -> JSObject {
    let object =
      isMapped
      ? heap.makeMappedArguments(prototype: realm.objectPrototype)
      : heap.makeObject(prototype: realm.objectPrototype)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.parameterMap.rawValue, values: []), of: object)
    let hidden = PropertyDescriptor.data(
      .number(Double(values.count)), writable: true, enumerable: false, configurable: true)
    _ = try? heap.defineOwnProperty(object, keys.length, hidden)
    for (index, value) in values.enumerated() {
      _ = try? heap.createDataProperty(object, .index(UInt32(index)), value)
    }
    let iterator = PropertyDescriptor.data(
      .object(realm.arrayValues), writable: true, enumerable: false, configurable: true)
    _ = try? heap.defineOwnProperty(object, .symbol(symbols.iterator), iterator)
    if !isMapped {
      let thrower = JSValue.object(realm.throwTypeError)
      _ = try? heap.defineOwnProperty(
        object, keys.callee,
        PropertyDescriptor(getter: thrower, setter: thrower, enumerable: false, configurable: false)
      )
    } else {
      _ = try? heap.defineOwnProperty(
        object, keys.callee, .data(callee, writable: true, enumerable: false, configurable: true))
    }
    return object
  }
}
