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
    case .boundFunction, .environment, .function, .hostFunction, .ordinary:
      ordinaryDefineOwnProperty(object, key, descriptor)
    }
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
