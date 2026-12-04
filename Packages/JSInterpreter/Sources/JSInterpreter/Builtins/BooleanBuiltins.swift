import JSHeap

/// Boolean objects (ECMA-262 section 20.3).
extension JSRuntime {
  mutating func installBooleanBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.booleanPrototype
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.booleanData.rawValue, values: [.boolean(false)]),
      of: prototype)
    defineConstructor("Boolean", 1, prototype: prototype, context, Self.booleanConstructor)
    defineMethod(prototype, "toString", 0, context, Self.booleanToString)
    defineMethod(prototype, "valueOf", 0, context, Self.booleanValueOf)
  }

  /// Boolean ( value ).
  ///
  /// ECMA-262 section 20.3.1.1: <https://tc39.es/ecma262/#sec-boolean-constructor-boolean-value>
  static func booleanConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let value = JSValue.boolean(runtime.toBoolean(runtime.argument(call, 0)))
    if call.newTarget.isUndefined { return value }
    let prototype = try runtime.prototype(from: call.newTarget) { $0.booleanPrototype }
    return .object(runtime.makeObject(prototype: prototype, slots: .booleanData, values: [value]))
  }

  /// Boolean.prototype.toString ( ).
  ///
  /// ECMA-262 section 20.3.3.2: <https://tc39.es/ecma262/#sec-boolean.prototype.tostring>
  static func booleanToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let boolean = try runtime.thisBooleanValue(call.this, "Boolean.prototype.toString")
    return .string(runtime.heap.makeString(boolean ? "true" : "false"))
  }

  /// Boolean.prototype.valueOf ( ).
  ///
  /// ECMA-262 section 20.3.3.3: <https://tc39.es/ecma262/#sec-boolean.prototype.valueof>
  static func booleanValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(try runtime.thisBooleanValue(call.this, "Boolean.prototype.valueOf"))
  }

  /// ThisBooleanValue ( value ).
  ///
  /// ECMA-262 section 20.3.3.3.1: <https://tc39.es/ecma262/#sec-thisbooleanvalue>
  mutating func thisBooleanValue(_ value: JSValue, _ method: String) throws(JSThrow) -> Bool {
    if let boolean = value.boolean ?? slotValue(of: value, .booleanData)?.boolean { return boolean }
    throw makeError(.typeError, "\(method) requires that 'this' be a Boolean")
  }
}
