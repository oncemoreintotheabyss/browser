import JSHeap

/// Property descriptors as objects, and the Object methods that use them.
extension JSRuntime {
  /// Object.defineProperty ( O, P, Attributes ).
  ///
  /// ECMA-262 section 20.1.2.4: <https://tc39.es/ecma262/#sec-object.defineproperty>
  static func objectDefineProperty(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.defineProperty(call)
  }

  private mutating func defineProperty(_ call: HostCall) throws(JSThrow) -> JSValue {
    guard let target = argument(call, 0).object else {
      throw makeError(.typeError, "Object.defineProperty called on non-object")
    }
    let key = try toPropertyKey(argument(call, 1))
    var descriptor = try toPropertyDescriptor(argument(call, 2))
    if heap.isArray(target), key == keys.length, let value = descriptor.value, value.isObject {
      descriptor.value = .number(try arrayLengthNumber(value))
    }
    let defined: Bool
    do {
      defined = try heap.defineOwnProperty(target, key, descriptor)
    } catch {
      throw objectOperationError(error)
    }
    if !defined {
      let name = heap.repairedSwiftString(of: try toString(keyValue(key)))
      throw makeError(.typeError, "Cannot redefine property: \(name)")
    }
    return argument(call, 0)
  }

  /// Object.setPrototypeOf ( O, proto ).
  static func objectSetPrototypeOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.setPrototype(call)
  }

  private mutating func setPrototype(_ call: HostCall) throws(JSThrow) -> JSValue {
    let value = argument(call, 0)
    let prototype = argument(call, 1)
    if value.isNullish {
      throw makeError(.typeError, "Object.setPrototypeOf called on null or undefined")
    }
    guard prototype.isObject || prototype.isNull else {
      throw makeError(.typeError, "Object prototype may only be an Object or null")
    }
    guard let object = value.object else { return value }
    if !heap.setPrototypeOf(object, to: prototype.object) {
      throw makeError(.typeError, "Cannot set the prototype")
    }
    return value
  }

  /// ToPropertyDescriptor ( Obj ).
  ///
  /// ECMA-262 section 6.2.6.5: <https://tc39.es/ecma262/#sec-topropertydescriptor>
  mutating func toPropertyDescriptor(_ value: JSValue) throws(JSThrow) -> PropertyDescriptor {
    guard let object = value.object else {
      throw makeError(.typeError, "Property description must be an object")
    }
    var descriptor = PropertyDescriptor()
    func field(_ runtime: inout JSRuntime, _ name: String) throws(JSThrow) -> JSValue? {
      let key = runtime.heap.propertyKey(name)
      guard runtime.heap.hasProperty(object, key) else { return nil }
      return try runtime.get(object, key, receiver: value)
    }
    if let enumerable = try field(&self, "enumerable") {
      descriptor.enumerable = toBoolean(enumerable)
    }
    if let configurable = try field(&self, "configurable") {
      descriptor.configurable = toBoolean(configurable)
    }
    if let fieldValue = try field(&self, "value") { descriptor.value = fieldValue }
    if let writable = try field(&self, "writable") { descriptor.writable = toBoolean(writable) }
    for (name, isGetter) in [("get", true), ("set", false)] {
      guard let accessor = try field(&self, name) else { continue }
      if !accessor.isUndefined, !heap.isCallable(accessor) {
        throw makeError(.typeError, "Getter or setter must be a function")
      }
      if isGetter { descriptor.getter = accessor } else { descriptor.setter = accessor }
    }
    if descriptor.isAccessorDescriptor, descriptor.isDataDescriptor {
      throw makeError(
        .typeError, "Invalid property descriptor: both accessors and a value or writable")
    }
    return descriptor
  }

  /// FromPropertyDescriptor ( Desc ).
  ///
  /// ECMA-262 section 6.2.6.4: <https://tc39.es/ecma262/#sec-frompropertydescriptor>
  mutating func fromPropertyDescriptor(_ descriptor: PropertyDescriptor) -> JSObject {
    let object = heap.makeObject(prototype: currentRealm.objectPrototype)
    var fields: [(String, JSValue)] = []
    if let value = descriptor.value { fields.append(("value", value)) }
    if let writable = descriptor.writable { fields.append(("writable", .boolean(writable))) }
    if let getter = descriptor.getter { fields.append(("get", getter)) }
    if let setter = descriptor.setter { fields.append(("set", setter)) }
    if let enumerable = descriptor.enumerable {
      fields.append(("enumerable", .boolean(enumerable)))
    }
    if let configurable = descriptor.configurable {
      fields.append(("configurable", .boolean(configurable)))
    }
    for (name, value) in fields {
      _ = try? heap.createDataProperty(object, heap.propertyKey(name), value)
    }
    return object
  }

  /// The string keys of an object, as an array: Object.getOwnPropertyNames
  /// and, keeping only enumerable ones, Object.keys.
  mutating func ownKeys(_ value: JSValue, onlyEnumerable: Bool) throws(JSThrow) -> JSValue {
    let object = try toObject(value)
    var names: [JSValue] = []
    for key in heap.ownPropertyKeys(object) where key.symbol == nil {
      if onlyEnumerable, heap.getOwnProperty(object, key)?.enumerable != true { continue }
      names.append(heap.value(of: key))
    }
    return .object(try makeArray(names, prototype: currentRealm.arrayPrototype))
  }
}
