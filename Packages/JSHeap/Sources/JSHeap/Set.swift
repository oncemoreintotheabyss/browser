extension JSHeap {
  /// [[Set]] ( P, V, Receiver ), which is OrdinarySet and
  /// OrdinarySetWithOwnDescriptor, followed up the prototype chain with a
  /// loop. An accessor's setter is user code, so it is returned for the
  /// interpreter to call; the result is then true.
  ///
  /// ECMA-262 sections 10.1.9.1 and 10.1.9.2: <https://tc39.es/ecma262/#sec-ordinarysetwithowndescriptor>
  @discardableResult
  public mutating func set(
    _ object: JSObject,
    _ key: PropertyKey,
    _ value: JSValue,
    receiver: JSValue
  ) throws(ObjectOperationError) -> SetResult {
    // Step 1 of OrdinarySetWithOwnDescriptor: no property anywhere on the
    // chain acts as a writable data property.
    let found =
      ownPropertyOnChain(from: object, key)
      ?? OwnProperty(attributes: .defaultData, value: .undefined)
    if found.isAccessor {
      if found.setter.isUndefined { return .completed(false) }
      return .callSetter(found.setter, receiver: receiver)
    }
    if !found.attributes.contains(.writable) { return .completed(false) }
    guard let receiverObject = receiver.object else { return .completed(false) }
    // receiver.[[GetOwnProperty]] and [[DefineOwnProperty]]: ordinary or
    // array here; a proxy receiver will need its own.
    guard let existing = self.ownProperty(of: receiverObject, key) else {
      return .completed(try createDataProperty(receiverObject, key, value))
    }
    if existing.isAccessor || !existing.attributes.contains(.writable) { return .completed(false) }
    return .completed(try defineOwnProperty(receiverObject, key, PropertyDescriptor(value: value)))
  }

  /// [[Set]] with the object as its own receiver: what `object[key] = value`
  /// does.
  @discardableResult
  public mutating func set(
    _ object: JSObject,
    _ key: PropertyKey,
    _ value: JSValue
  ) throws(ObjectOperationError) -> SetResult {
    try set(object, key, value, receiver: .object(object))
  }

  /// The first own property for `key` on the object or its prototype chain:
  /// the ownDesc that OrdinarySetWithOwnDescriptor ends up acting on.
  private func ownPropertyOnChain(from object: JSObject, _ key: PropertyKey) -> OwnProperty? {
    var cursor: JSObject? = object
    while let current = cursor {
      if let property = ownProperty(of: current, key) { return property }
      cursor = getPrototypeOf(current)
    }
    return nil
  }
}
