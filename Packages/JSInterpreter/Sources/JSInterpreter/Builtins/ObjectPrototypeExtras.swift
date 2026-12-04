import JSHeap

/// Object.prototype.toLocaleString (ECMA-262 section 20.1.3.5) and the
/// legacy accessor methods and `__proto__` of Annex B (B.2.2).
extension JSRuntime {
  mutating func installObjectPrototypeExtras(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "toLocaleString", 0, context, Self.objectToLocaleString)
    defineMethod(prototype, "__defineGetter__", 2, context, Self.defineLegacyAccessor(getter: true))
    defineMethod(
      prototype, "__defineSetter__", 2, context, Self.defineLegacyAccessor(getter: false))
    defineMethod(prototype, "__lookupGetter__", 1, context, Self.lookupLegacyAccessor(getter: true))
    defineMethod(
      prototype, "__lookupSetter__", 1, context, Self.lookupLegacyAccessor(getter: false))
    let getter = makeBuiltin(
      "get __proto__", length: 0, realm: context.index, prototype: context.realm.functionPrototype,
      Self.objectProtoGetter)
    let setter = makeBuiltin(
      "set __proto__", length: 1, realm: context.index, prototype: context.realm.functionPrototype,
      Self.objectProtoSetter)
    _ = try? heap.defineOwnProperty(
      prototype, heap.propertyKey("__proto__"),
      PropertyDescriptor(
        getter: .object(getter), setter: .object(setter), enumerable: false, configurable: true))
  }

  /// Object.prototype.toLocaleString ( [ reserved1 [ , reserved2 ] ] ).
  static func objectToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = try runtime.getValue(call.this, runtime.keys.toString)
    guard runtime.heap.isCallable(method) else {
      throw runtime.makeError(.typeError, "toString is not a function")
    }
    return try runtime.callFunction(method, this: call.this, arguments: [])
  }

  /// get Object.prototype.__proto__.
  static func objectProtoGetter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let object = try runtime.toObject(call.this)
    return runtime.heap.getPrototypeOf(object).map(JSValue.object) ?? .null
  }

  /// set Object.prototype.__proto__.
  static func objectProtoSetter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.this.isNullish {
      throw runtime.makeError(.typeError, "set __proto__ called on null or undefined")
    }
    let prototype = runtime.argument(call, 0)
    guard prototype.isObject || prototype.isNull, let object = call.this.object else {
      return .undefined
    }
    if !runtime.heap.setPrototypeOf(object, to: prototype.object) {
      throw runtime.makeError(.typeError, "Cannot set the prototype")
    }
    return .undefined
  }

  /// Object.prototype.__defineGetter__ and __defineSetter__.
  static func defineLegacyAccessor(getter: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let object = try runtime.toObject(call.this)
      let function = runtime.argument(call, 1)
      guard runtime.heap.isCallable(function) else {
        throw runtime.makeError(.typeError, "Accessor must be a function")
      }
      var descriptor = PropertyDescriptor(enumerable: true, configurable: true)
      if getter { descriptor.getter = function } else { descriptor.setter = function }
      let key = try runtime.toPropertyKey(runtime.argument(call, 0))
      try runtime.definePropertyOrThrow(object, key, descriptor)
      return .undefined
    }
  }

  /// Object.prototype.__lookupGetter__ and __lookupSetter__.
  static func lookupLegacyAccessor(getter: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      var current: JSObject? = try runtime.toObject(call.this)
      let key = try runtime.toPropertyKey(runtime.argument(call, 0))
      while let object = current {
        if let descriptor = runtime.heap.getOwnProperty(object, key) {
          guard descriptor.isAccessorDescriptor else { return .undefined }
          return (getter ? descriptor.getter : descriptor.setter) ?? .undefined
        }
        current = runtime.heap.getPrototypeOf(object)
      }
      return .undefined
    }
  }
}
