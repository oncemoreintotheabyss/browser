import JSHeap

/// The Reflect object (ECMA-262 section 28.1): the internal methods as
/// functions.
extension JSRuntime {
  mutating func installReflectBuiltins(_ context: inout RealmContext) {
    let reflect = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey("Reflect"), .object(reflect))
    defineToStringTag(reflect, "Reflect")
    defineMethod(reflect, "apply", 3, context, Self.reflectApply)
    defineMethod(reflect, "construct", 2, context, Self.reflectConstruct)
    defineMethod(reflect, "defineProperty", 3, context, Self.reflectDefineProperty)
    defineMethod(reflect, "deleteProperty", 2, context, Self.reflectDeleteProperty)
    defineMethod(reflect, "get", 2, context, Self.reflectGet)
    defineMethod(
      reflect, "getOwnPropertyDescriptor", 2, context, Self.reflectGetOwnPropertyDescriptor)
    defineMethod(reflect, "getPrototypeOf", 1, context, Self.reflectGetPrototypeOf)
    defineMethod(reflect, "has", 2, context, Self.reflectHas)
    defineMethod(reflect, "isExtensible", 1, context, Self.reflectIsExtensible)
    defineMethod(reflect, "ownKeys", 1, context, Self.reflectOwnKeys)
    defineMethod(reflect, "preventExtensions", 1, context, Self.reflectPreventExtensions)
    defineMethod(reflect, "set", 3, context, Self.reflectSet)
    defineMethod(reflect, "setPrototypeOf", 2, context, Self.reflectSetPrototypeOf)
  }

  /// The target of a Reflect function, which must be an object.
  private mutating func reflectTarget(_ call: HostCall, _ method: String) throws(JSThrow)
    -> JSObject
  {
    guard let target = argument(call, 0).object else {
      throw makeError(.typeError, "Reflect.\(method) called on non-object")
    }
    return target
  }

  /// Reflect.apply ( target, thisArgument, argumentsList ).
  static func reflectApply(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let target = runtime.argument(call, 0)
    guard runtime.heap.isCallable(target) else {
      throw runtime.makeError(.typeError, "Reflect.apply target is not a function")
    }
    let list = runtime.argument(call, 2)
    guard list.isObject else {
      throw runtime.makeError(.typeError, "Reflect.apply arguments list is not an object")
    }
    let arguments = try runtime.listFromArrayLike(list)
    return try runtime.callFunction(target, this: runtime.argument(call, 1), arguments: arguments)
  }

  /// Reflect.construct ( target, argumentsList [ , newTarget ] ).
  static func reflectConstruct(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = runtime.argument(call, 0)
    guard runtime.heap.isConstructor(target) else {
      throw runtime.makeError(.typeError, "Reflect.construct target is not a constructor")
    }
    let newTarget = call.argumentCount > 2 ? runtime.argument(call, 2) : target
    guard runtime.heap.isConstructor(newTarget) else {
      throw runtime.makeError(.typeError, "Reflect.construct newTarget is not a constructor")
    }
    let list = runtime.argument(call, 1)
    guard list.isObject else {
      throw runtime.makeError(.typeError, "Reflect.construct arguments list is not an object")
    }
    let arguments = try runtime.listFromArrayLike(list)
    return try runtime.constructFunction(target, arguments: arguments, newTarget: newTarget)
  }

  /// Reflect.defineProperty ( target, propertyKey, attributes ).
  static func reflectDefineProperty(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.reflectTarget(call, "defineProperty")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    let descriptor = try runtime.toPropertyDescriptor(runtime.argument(call, 2))
    return .boolean(try runtime.defineOwnProperty(target, key, descriptor))
  }

  /// Reflect.deleteProperty ( target, propertyKey ).
  static func reflectDeleteProperty(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.reflectTarget(call, "deleteProperty")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    return .boolean(runtime.heap.delete(target, key))
  }

  /// Reflect.get ( target, propertyKey [ , receiver ] ).
  static func reflectGet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let target = try runtime.reflectTarget(call, "get")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    let receiver = call.argumentCount > 2 ? runtime.argument(call, 2) : .object(target)
    return try runtime.get(target, key, receiver: receiver)
  }

  /// Reflect.getOwnPropertyDescriptor ( target, propertyKey ).
  static func reflectGetOwnPropertyDescriptor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let target = try runtime.reflectTarget(call, "getOwnPropertyDescriptor")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    guard let descriptor = runtime.heap.getOwnProperty(target, key) else { return .undefined }
    return .object(runtime.fromPropertyDescriptor(descriptor))
  }

  /// Reflect.getPrototypeOf ( target ).
  static func reflectGetPrototypeOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.reflectTarget(call, "getPrototypeOf")
    return runtime.heap.getPrototypeOf(target).map(JSValue.object) ?? .null
  }

  /// Reflect.has ( target, propertyKey ).
  static func reflectHas(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let target = try runtime.reflectTarget(call, "has")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    return .boolean(runtime.heap.hasProperty(target, key))
  }

  /// Reflect.isExtensible ( target ).
  static func reflectIsExtensible(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.heap.isExtensible(try runtime.reflectTarget(call, "isExtensible")))
  }

  /// Reflect.ownKeys ( target ).
  static func reflectOwnKeys(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.reflectTarget(call, "ownKeys")
    let keys = runtime.heap.ownPropertyKeys(target).map { runtime.keyValue($0) }
    return try runtime.arrayFromList(keys)
  }

  /// Reflect.preventExtensions ( target ).
  static func reflectPreventExtensions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .boolean(runtime.heap.preventExtensions(try runtime.reflectTarget(call, "preventExtensions")))
  }

  /// Reflect.set ( target, propertyKey, V [ , receiver ] ).
  static func reflectSet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let target = try runtime.reflectTarget(call, "set")
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    let receiver = call.argumentCount > 3 ? runtime.argument(call, 3) : .object(target)
    return .boolean(try runtime.set(target, key, runtime.argument(call, 2), receiver: receiver))
  }

  /// Reflect.setPrototypeOf ( target, proto ).
  static func reflectSetPrototypeOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.reflectTarget(call, "setPrototypeOf")
    let prototype = runtime.argument(call, 1)
    guard prototype.isObject || prototype.isNull else {
      throw runtime.makeError(.typeError, "Object prototype may only be an Object or null")
    }
    return .boolean(runtime.heap.setPrototypeOf(target, to: prototype.object))
  }
}
