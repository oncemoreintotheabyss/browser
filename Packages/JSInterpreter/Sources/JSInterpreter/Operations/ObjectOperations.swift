import JSHeap

/// The operations on objects of ECMA-262 section 7.3 that built-ins share:
/// the internal methods with their errors turned into language errors, and
/// the "OrThrow" forms.
extension JSRuntime {
  /// [[DefineOwnProperty]], with ArraySetLength's conversion of an object
  /// given as an array's new length, and TypedArraySetElement's ToNumber or
  /// ToBigInt of an element's value the heap cannot convert itself.
  mutating func defineOwnProperty(
    _ object: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(JSThrow) -> Bool {
    if heap.isProxy(object) { return try proxyDefineOwnProperty(object, key, descriptor) }
    var descriptor = descriptor
    if heap.isArray(object), key == keys.length, let value = descriptor.value, value.isObject {
      descriptor.value = .number(try arrayLengthNumber(value))
    }
    do {
      return try heap.defineOwnProperty(object, key, descriptor)
    } catch .needsNumber {
      // The typed array accepted the descriptor; TypedArraySetElement
      // converts the value, then writes it if the element still exists.
      let converted = try toElementValue(descriptor.value ?? .undefined, for: object)
      if let index = numericIndex(key) {
        heap.setTypedArrayElement(object, at: index, value: converted)
      }
      return true
    } catch {
      throw objectOperationError(error)
    }
  }

  /// DefinePropertyOrThrow ( O, P, desc ).
  ///
  /// ECMA-262 section 7.3.8: <https://tc39.es/ecma262/#sec-definepropertyorthrow>
  mutating func definePropertyOrThrow(
    _ object: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(JSThrow) {
    guard try defineOwnProperty(object, key, descriptor) else {
      throw makeError(.typeError, "Cannot redefine property: \(keyDescription(key))")
    }
  }

  /// CreateDataPropertyOrThrow ( O, P, V ).
  ///
  /// ECMA-262 section 7.3.7: <https://tc39.es/ecma262/#sec-createdatapropertyorthrow>
  mutating func createDataPropertyOrThrow(_ object: JSObject, _ key: PropertyKey, _ value: JSValue)
    throws(JSThrow)
  {
    try definePropertyOrThrow(object, key, .data(value))
  }

  /// [[Set]] ( P, V, Receiver ), calling the setter the heap hands back.
  mutating func set(_ object: JSObject, _ key: PropertyKey, _ value: JSValue, receiver: JSValue)
    throws(JSThrow) -> Bool
  {
    let result: SetResult
    do {
      result = try heap.set(object, key, value, receiver: receiver)
    } catch .needsPrimitive where value.isObject {
      return try set(object, key, .number(arrayLengthNumber(value)), receiver: receiver)
    } catch .needsNumber {
      // The receiver is the typed array whose element is being set.
      let typedArray = receiver.object ?? object
      return try set(object, key, toElementValue(value, for: typedArray), receiver: receiver)
    } catch {
      throw objectOperationError(error)
    }
    switch result {
    case .completed(let succeeded): return succeeded
    case .callSetter(let setter, let receiver):
      _ = try callFunction(setter, this: receiver, arguments: [value])
      return true
    case .proxy(let proxy): return try proxySet(proxy, key, value, receiver: receiver)
    case .defineOnReceiver:
      guard let receiverObject = receiver.object else { return false }
      return try setOnReceiver(receiverObject, key, value)
    }
  }

  /// Set ( O, P, V, true ).
  ///
  /// ECMA-262 section 7.3.4: <https://tc39.es/ecma262/#sec-set-o-p-v-throw>
  mutating func setOrThrow(_ object: JSObject, _ key: PropertyKey, _ value: JSValue)
    throws(JSThrow)
  {
    guard try set(object, key, value, receiver: .object(object)) else {
      throw makeError(.typeError, "Cannot assign to read only property '\(keyDescription(key))'")
    }
  }

  /// DeletePropertyOrThrow ( O, P ).
  ///
  /// ECMA-262 section 7.3.10: <https://tc39.es/ecma262/#sec-deletepropertyorthrow>
  mutating func deletePropertyOrThrow(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) {
    guard try delete(object, key) else {
      throw makeError(.typeError, "Cannot delete property '\(keyDescription(key))'")
    }
  }

  /// HasOwnProperty ( O, P ).
  mutating func hasOwnProperty(_ object: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    try getOwnProperty(object, key) != nil
  }

  /// A key as text for an error message.
  func keyDescription(_ key: PropertyKey) -> String {
    if let index = key.arrayIndex { return String(index) }
    if let atom = key.atom { return heap.repairedSwiftString(of: atom) }
    return "symbol"
  }

  /// A callback argument, or a TypeError when it is not callable.
  mutating func callableArgument(_ call: HostCall, _ index: Int, _ method: String)
    throws(JSThrow) -> JSValue
  {
    let function = argument(call, index)
    guard heap.isCallable(function) else {
      throw makeError(.typeError, "\(method): \(display(function)) is not a function")
    }
    return function
  }

  /// SetIntegrityLevel ( O, level ): sealed, or frozen as well.
  ///
  /// ECMA-262 section 7.3.15: <https://tc39.es/ecma262/#sec-setintegritylevel>
  mutating func setIntegrityLevel(_ object: JSObject, frozen: Bool) throws(JSThrow) -> Bool {
    guard try preventExtensions(object) else { return false }
    for key in try ownPropertyKeys(object) {
      var descriptor = PropertyDescriptor(configurable: false)
      if frozen, let current = try getOwnProperty(object, key), !current.isAccessorDescriptor {
        descriptor.writable = false
      }
      try definePropertyOrThrow(object, key, descriptor)
    }
    return true
  }

  /// TestIntegrityLevel ( O, level ).
  ///
  /// ECMA-262 section 7.3.16: <https://tc39.es/ecma262/#sec-testintegritylevel>
  mutating func testIntegrityLevel(_ object: JSObject, frozen: Bool) throws(JSThrow) -> Bool {
    if try isExtensible(object) { return false }
    for key in try ownPropertyKeys(object) {
      guard let current = try getOwnProperty(object, key) else { continue }
      if current.configurable == true { return false }
      if frozen, current.isDataDescriptor, current.writable == true { return false }
    }
    return true
  }

  /// CreateArrayFromList ( elements ) in the running realm.
  mutating func arrayFromList(_ elements: [JSValue]) throws(JSThrow) -> JSValue {
    .object(try makeArray(elements, prototype: currentRealm.arrayPrototype))
  }
}
