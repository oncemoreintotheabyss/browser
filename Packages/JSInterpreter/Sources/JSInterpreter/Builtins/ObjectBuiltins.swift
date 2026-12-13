import JSHeap

/// The Object constructor and %Object.prototype% (ECMA-262 section 20.1).
extension JSRuntime {
  mutating func installObjectBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.objectPrototype
    let object = defineConstructor(
      "Object", 1, prototype: prototype, context, Self.objectConstructor)
    defineMethod(prototype, "hasOwnProperty", 1, context, Self.objectHasOwnProperty)
    defineMethod(prototype, "propertyIsEnumerable", 1, context, Self.objectPropertyIsEnumerable)
    defineMethod(prototype, "isPrototypeOf", 1, context, Self.objectIsPrototypeOf)
    defineMethod(prototype, "valueOf", 0, context, Self.objectValueOf)
    defineMethod(prototype, "toString", 0, context, Self.objectToString)
    defineMethod(object, "create", 2, context, Self.objectCreate)
    defineMethod(object, "defineProperty", 3, context, Self.objectDefineProperty)
    defineMethod(object, "freeze", 1, context, Self.objectFreeze)
    defineMethod(
      object, "getOwnPropertyDescriptor", 2, context, Self.objectGetOwnPropertyDescriptor)
    defineMethod(object, "getOwnPropertyNames", 1, context, Self.objectGetOwnPropertyNames)
    defineMethod(object, "getPrototypeOf", 1, context, Self.objectGetPrototypeOf)
    defineMethod(object, "isExtensible", 1, context, Self.objectIsExtensible)
    defineMethod(object, "keys", 1, context, Self.objectKeys)
    defineMethod(object, "preventExtensions", 1, context, Self.objectPreventExtensions)
    defineMethod(object, "setPrototypeOf", 2, context, Self.objectSetPrototypeOf)
    installObjectStatics(object, context)
    installObjectPrototypeExtras(prototype, context)
  }

  static func objectConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if !call.newTarget.isUndefined, call.newTarget != call.callee {
      let prototype = try runtime.prototype(from: call.newTarget) { $0.objectPrototype }
      return .object(runtime.heap.makeObject(prototype: prototype))
    }
    let value = runtime.argument(call, 0)
    if value.isNullish {
      return .object(runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype))
    }
    return .object(try runtime.toObject(value))
  }

  static func objectHasOwnProperty(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let key = try runtime.toPropertyKey(runtime.argument(call, 0))
    let object = try runtime.toObject(call.this)
    return .boolean(try runtime.hasOwnProperty(object, key))
  }

  static func objectPropertyIsEnumerable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let key = try runtime.toPropertyKey(runtime.argument(call, 0))
    let object = try runtime.toObject(call.this)
    return .boolean(try runtime.isEnumerableOwnProperty(object, key))
  }

  static func objectIsPrototypeOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard var current = runtime.argument(call, 0).object else { return .false }
    let object = try runtime.toObject(call.this)
    while let next = try runtime.getPrototypeOf(current) {
      if next == object { return .true }
      current = next
    }
    return .false
  }

  static func objectValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    .object(try runtime.toObject(call.this))
  }

  static func objectToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.objectToString(call.this)
  }

  static func objectCreate(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let prototype = runtime.argument(call, 0)
    guard prototype.isObject || prototype.isNull else {
      throw runtime.makeError(.typeError, "Object prototype may only be an Object or null")
    }
    let object = runtime.heap.makeObject(prototype: prototype.object)
    let properties = runtime.argument(call, 1)
    if !properties.isUndefined {
      let scope = runtime.heap.openRootScope()
      defer { runtime.heap.closeRootScope(scope) }
      _ = runtime.heap.root(.object(object))
      try runtime.defineProperties(object, properties)
    }
    return .object(object)
  }

  static func objectGetPrototypeOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let target = try runtime.toObject(runtime.argument(call, 0))
    return try runtime.getPrototypeOf(target).map(JSValue.object) ?? .null
  }

  static func objectGetOwnPropertyDescriptor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let target = try runtime.toObject(runtime.argument(call, 0))
    let key = try runtime.toPropertyKey(runtime.argument(call, 1))
    guard let descriptor = try runtime.getOwnProperty(target, key) else { return .undefined }
    return .object(runtime.fromPropertyDescriptor(descriptor))
  }

  static func objectGetOwnPropertyNames(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.ownKeys(runtime.argument(call, 0), onlyEnumerable: false)
  }

  static func objectKeys(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try runtime.ownKeys(runtime.argument(call, 0), onlyEnumerable: true)
  }

  static func objectIsExtensible(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let target = runtime.argument(call, 0).object else { return .false }
    return .boolean(try runtime.isExtensible(target))
  }

  static func objectPreventExtensions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if let target = runtime.argument(call, 0).object, try !runtime.preventExtensions(target) {
      throw runtime.makeError(.typeError, "Cannot prevent extensions")
    }
    return runtime.argument(call, 0)
  }

  /// Object.freeze ( O ): SetIntegrityLevel frozen.
  static func objectFreeze(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    guard let target = runtime.argument(call, 0).object else { return runtime.argument(call, 0) }
    guard try runtime.setIntegrityLevel(target, frozen: true) else {
      throw runtime.makeError(.typeError, "Cannot freeze the object")
    }
    return runtime.argument(call, 0)
  }

  /// Object.prototype.toString ( ).
  ///
  /// ECMA-262 section 20.1.3.6: <https://tc39.es/ecma262/#sec-object.prototype.tostring>
  mutating func objectToString(_ value: JSValue) throws(JSThrow) -> JSValue {
    if value.isUndefined { return .string(heap.makeString("[object Undefined]")) }
    if value.isNull { return .string(heap.makeString("[object Null]")) }
    let object = try toObject(value)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(object))
    var tag = try builtinTag(of: object)
    let custom = try get(object, .symbol(symbols.toStringTag), receiver: .object(object))
    if let string = custom.string { tag = heap.repairedSwiftString(of: string) }
    return .string(heap.makeString("[object \(tag)]"))
  }

  /// The builtinTag of Object.prototype.toString: from the object's kind
  /// and internal slots.
  private mutating func builtinTag(of object: JSObject) throws(JSThrow) -> String {
    if try isArray(.object(object)) { return "Array" }
    if heap.isCallable(.object(object)) { return "Function" }
    if heap.getOwnProperty(object, keys.callee) != nil { return "Arguments" }
    switch heap.internalSlots(of: object).flatMap({ InternalSlotKind(rawValue: $0.kind) }) {
    case .booleanData: return "Boolean"
    case .dateValue: return "Date"
    case .errorData: return "Error"
    case .numberData: return "Number"
    case .regExp: return "RegExp"
    case .stringData: return "String"
    default: return "Object"
    }
  }
}
