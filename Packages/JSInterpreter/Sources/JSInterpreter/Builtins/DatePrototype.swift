import JSHeap

/// Date.prototype's string conversions, `toJSON`, and @@toPrimitive
/// (ECMA-262 section 21.4.4).
extension JSRuntime {
  mutating func installDatePrototype(_ prototype: JSObject, _ context: RealmContext) {
    let localForms: [(String, (borrowing JSRuntime, Double) -> String)] = [
      ("toDateString", { runtime, time in Self.datePart(runtime.localTime(time)) }),
      ("toLocaleDateString", { runtime, time in Self.datePart(runtime.localTime(time)) }),
      ("toLocaleString", { runtime, time in runtime.dateString(time) }),
      ("toLocaleTimeString", { runtime, time in runtime.localTimeString(time) }),
      ("toString", { runtime, time in runtime.dateString(time) }),
      ("toTimeString", { runtime, time in runtime.localTimeString(time) }),
    ]
    for (name, form) in localForms {
      defineMethod(prototype, name, 0, context, Self.dateFormatter(name, form))
    }
    defineMethod(prototype, "toISOString", 0, context, Self.dateToISOString)
    defineMethod(prototype, "toJSON", 1, context, Self.dateToJSON)
    let utcString = defineMethod(
      prototype, "toUTCString", 0, context, Self.dateFormatter("toUTCString") { Self.utcString($1) }
    )
    // Annex B: toGMTString is the same function object as toUTCString.
    defineBuiltinProperty(prototype, heap.propertyKey("toGMTString"), .object(utcString))
    let toPrimitive = makeBuiltin(
      "[Symbol.toPrimitive]", length: 1, realm: context.index,
      prototype: context.realm.functionPrototype, Self.dateToPrimitive)
    _ = try? heap.defineOwnProperty(
      prototype, .symbol(symbols.toPrimitive),
      .data(.object(toPrimitive), writable: false, enumerable: false, configurable: true))
  }

  /// TimeString and TimeZoneString of a time value, or `Invalid Date`.
  func localTimeString(_ time: Double) -> String {
    Self.timePart(localTime(time)) + timeZonePart(time)
  }

  /// A method that formats this time value, `Invalid Date` for NaN.
  static func dateFormatter(
    _ name: String,
    _ form: @escaping (borrowing JSRuntime, Double) -> String
  ) -> HostFunction {
    { (runtime: inout JSRuntime, call: HostCall) throws(JSThrow) -> JSValue in
      let time = try runtime.thisTimeValue(call.this, "Date.prototype.\(name)")
      let text = time.isNaN ? "Invalid Date" : form(runtime, time)
      return .string(runtime.heap.makeString(text))
    }
  }

  /// Date.prototype.toISOString ( ).
  ///
  /// ECMA-262 section 21.4.4.36: <https://tc39.es/ecma262/#sec-date.prototype.toisostring>
  static func dateToISOString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisTimeValue(call.this, "Date.prototype.toISOString")
    guard time.isFinite else { throw runtime.makeError(.rangeError, "Invalid time value") }
    return .string(runtime.heap.makeString(isoString(time)))
  }

  /// Date.prototype.toJSON ( key ): null for a non-finite time value, else
  /// whatever the object's `toISOString` returns.
  ///
  /// ECMA-262 section 21.4.4.37: <https://tc39.es/ecma262/#sec-date.prototype.tojson>
  static func dateToJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let object = try runtime.toObject(call.this)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(object))
    let primitive = try runtime.toPrimitive(.object(object), preferring: .number)
    if let number = primitive.number, !number.isFinite { return .null }
    let method = try runtime.get(
      object, runtime.heap.propertyKey("toISOString"), receiver: .object(object))
    guard runtime.heap.isCallable(method) else {
      throw runtime.makeError(.typeError, "toISOString is not a function")
    }
    return try runtime.callFunction(method, this: .object(object), arguments: [])
  }

  /// Date.prototype [ @@toPrimitive ] ( hint ): `default` is `string`.
  ///
  /// ECMA-262 section 21.4.4.45: <https://tc39.es/ecma262/#sec-date.prototype-%symbol.toprimitive%>
  static func dateToPrimitive(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = call.this.object else {
      throw runtime.makeError(.typeError, "Date.prototype[Symbol.toPrimitive] needs an object")
    }
    let hint = runtime.argument(call, 0).string.map { runtime.heap.repairedSwiftString(of: $0) }
    switch hint {
    case "default", "string": return try runtime.ordinaryToPrimitive(object, preferring: .string)
    case "number": return try runtime.ordinaryToPrimitive(object, preferring: .number)
    default: throw runtime.makeError(.typeError, "Invalid hint for Symbol.toPrimitive")
    }
  }
}
