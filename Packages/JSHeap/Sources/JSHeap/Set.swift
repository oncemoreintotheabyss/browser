extension JSHeap {
  /// [[Set]] ( P, V, Receiver ), which is OrdinarySet and
  /// OrdinarySetWithOwnDescriptor, followed up the prototype chain with a
  /// loop. An accessor's setter is user code, so it is returned for the
  /// interpreter to call; the result is then true.
  ///
  /// ECMA-262 sections 10.1.9.1 and 10.1.9.2:
  /// <https://tc39.es/ecma262/#sec-ordinarysetwithowndescriptor>
  @discardableResult
  public mutating func set(
    _ object: JSObject,
    _ key: PropertyKey,
    _ value: JSValue,
    receiver: JSValue
  ) throws(ObjectOperationError) -> SetResult {
    if receiver == .object(object), appendElement(object, key, value) { return .completed(true) }
    let found = ownPropertyOnChain(from: object, key)
    if case .proxy(let proxy) = found { return .proxy(proxy) }
    if case .typedArray(let typedArray, let index) = found {
      return try typedArraySet(typedArray, index, key, value, receiver: receiver)
    }
    if case .property(let holder, let property) = found {
      if property.isAccessor {
        if property.setter.isUndefined { return .completed(false) }
        return .callSetter(property.setter, receiver: receiver)
      }
      if !property.attributes.contains(.writable) { return .completed(false) }
      if receiver == .object(holder), !(key == lengthKey && isArray(holder)) {
        // The receiver's own property is this writable data property, and
        // [[DefineOwnProperty]] with only a [[Value]] replaces its value and
        // nothing else (for an array, an index it has is below its length).
        replaceOwnProperty(
          OwnProperty(attributes: property.attributes, value: value), of: holder, key)
        return .completed(true)
      }
    } else if receiver == .object(object), objects[object.index].kind != .array {
      // Nothing on the chain, and the receiver has no own property: this is
      // CreateDataProperty on an object with the ordinary
      // [[DefineOwnProperty]] (every kind but arrays).
      guard isExtensible(object) else { return .completed(false) }
      addOwnProperty(OwnProperty(attributes: .defaultData, value: value), to: object, key)
      return .completed(true)
    }
    return try setOnReceiver(key, value, receiver: receiver)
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

  /// Steps 2.b to 2.e of OrdinarySetWithOwnDescriptor, once ownDesc is known
  /// to be a writable data property (or absent everywhere on the chain).
  private mutating func setOnReceiver(
    _ key: PropertyKey,
    _ value: JSValue,
    receiver: JSValue
  ) throws(ObjectOperationError) -> SetResult {
    guard let receiverObject = receiver.object else { return .completed(false) }
    // A proxy's [[GetOwnProperty]] and [[DefineOwnProperty]] run its traps.
    if isProxy(receiverObject) { return .defineOnReceiver }
    guard let existing = ownProperty(of: receiverObject, key) else {
      return .completed(try createDataProperty(receiverObject, key, value))
    }
    if existing.isAccessor || !existing.attributes.contains(.writable) { return .completed(false) }
    return .completed(try defineOwnProperty(receiverObject, key, PropertyDescriptor(value: value)))
  }

  /// A typed array's [[Set]] for a numeric key, reached on the object or
  /// its prototype chain: the element itself when the typed array is the
  /// receiver, nothing for a missing element, and otherwise OrdinarySet
  /// with the element as ownDesc, which defines the property on the
  /// receiver. Over an immutable buffer it fails first.
  ///
  /// ECMA-262 section 10.4.5.5: <https://tc39.es/ecma262/#sec-typedarray-set>
  private mutating func typedArraySet(
    _ typedArray: JSObject,
    _ index: Double,
    _ key: PropertyKey,
    _ value: JSValue,
    receiver: JSValue
  ) throws(ObjectOperationError) -> SetResult {
    if isBackedByImmutableBuffer(typedArray) { return .completed(false) }
    if receiver == .object(typedArray) {
      try setTypedArrayElement(typedArray, at: index, converting: value)
      return .completed(true)
    }
    guard isValidIntegerIndex(typedArray, index) else { return .completed(true) }
    return try setOnReceiver(key, value, receiver: receiver)
  }

  /// The first own property for `key` on the object or its prototype chain,
  /// and the object that has it: the ownDesc OrdinarySetWithOwnDescriptor
  /// ends up acting on. A typed array met first with a numeric key ends the
  /// walk instead, since its own [[Set]] decides, and so does a proxy.
  private func ownPropertyOnChain(from object: JSObject, _ key: PropertyKey) -> SetTarget? {
    var cursor: JSObject? = object
    while let current = cursor {
      if isProxy(current) { return .proxy(current) }
      if let index = typedArrayIndex(current, key) { return .typedArray(current, index) }
      if let property = ownProperty(of: current, key) { return .property(current, property) }
      cursor = getPrototypeOf(current)
    }
    return nil
  }
}

/// What [[Set]] found walking up the prototype chain.
private enum SetTarget {
  case property(JSObject, OwnProperty)
  case proxy(JSObject)
  case typedArray(JSObject, Double)
}
