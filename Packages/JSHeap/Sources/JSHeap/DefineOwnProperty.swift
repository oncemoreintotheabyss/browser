extension JSHeap {
  /// [[DefineOwnProperty]] ( P, Desc ): true if the property now matches the
  /// descriptor, false if the object's invariants refused it. An array uses
  /// its own method (10.4.2.1), which can throw a RangeError.
  ///
  /// ECMA-262 section 10.1.6:
  /// <https://tc39.es/ecma262/#sec-ordinary-object-internal-methods-and-internal-slots-defineownproperty-p-desc>
  @discardableResult
  public mutating func defineOwnProperty(
    _ object: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(ObjectOperationError) -> Bool {
    switch objects[object.index].kind {
    case .array: try arrayDefineOwnProperty(object, key, descriptor)
    case .boundFunction, .callableProxy, .environment, .function, .hostFunction, .ordinary, .proxy:
      ordinaryDefineOwnProperty(object, key, descriptor)
    case .mappedArguments:
      if let index = key.arrayIndex {
        mappedArgumentsDefineOwnProperty(object, index, descriptor)
      } else {
        ordinaryDefineOwnProperty(object, key, descriptor)
      }
    case .typedArray:
      if let index = typedArrayIndex(object, key) {
        try typedArrayDefineOwnProperty(object, index, descriptor)
      } else {
        ordinaryDefineOwnProperty(object, key, descriptor)
      }
    }
  }

  /// A typed array's [[DefineOwnProperty]] for a numeric key: only an
  /// element that exists, and only as a writable, enumerable, configurable
  /// data property, whose value is written with TypedArraySetElement. Over
  /// an immutable buffer, only a descriptor the element already matches.
  ///
  /// ECMA-262 section 10.4.5.3: <https://tc39.es/ecma262/#sec-typedarray-defineownproperty>
  mutating func typedArrayDefineOwnProperty(
    _ object: JSObject,
    _ index: Double,
    _ descriptor: PropertyDescriptor
  ) throws(ObjectOperationError) -> Bool {
    if isValidIntegerIndex(object, index), isBackedByImmutableBuffer(object) {
      let current = OwnProperty(
        attributes: [.enumerable], value: typedArrayElement(object, at: index))
      let outcome = validateAndApplyPropertyDescriptor(
        extensible: false, descriptor, current: current)
      // A descriptor that passes changes nothing a non-writable,
      // non-configurable element could change, so nothing is written.
      return outcome != .rejected
    }
    guard isValidIntegerIndex(object, index), descriptor.configurable != false,
      descriptor.enumerable != false, !descriptor.isAccessorDescriptor,
      descriptor.writable != false
    else { return false }
    if let value = descriptor.value {
      try setTypedArrayElement(object, at: index, converting: value)
    }
    return true
  }

  /// OrdinaryDefineOwnProperty ( O, P, Desc ).
  ///
  /// ECMA-262 section 10.1.6.1: <https://tc39.es/ecma262/#sec-ordinarydefineownproperty>
  mutating func ordinaryDefineOwnProperty(
    _ object: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) -> Bool {
    let current = ownProperty(of: object, key)
    let outcome = validateAndApplyPropertyDescriptor(
      extensible: isExtensible(object), descriptor, current: current)
    switch outcome {
    case .rejected: return false
    case .accepted: return true
    case .create(let property): addOwnProperty(property, to: object, key)
    case .replace(let property): replaceOwnProperty(property, of: object, key)
    }
    return true
  }

  /// CreateDataProperty ( O, P, V ): define a writable, enumerable,
  /// configurable data property.
  ///
  /// ECMA-262 section 7.3.5: <https://tc39.es/ecma262/#sec-createdataproperty>
  @discardableResult
  public mutating func createDataProperty(
    _ object: JSObject,
    _ key: PropertyKey,
    _ value: JSValue
  ) throws(ObjectOperationError) -> Bool {
    try defineOwnProperty(object, key, .data(value))
  }
}
