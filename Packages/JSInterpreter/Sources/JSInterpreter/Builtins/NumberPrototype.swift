import JSHeap
import JSNumerics

/// The properties of the Number prototype object (ECMA-262 section 21.1.3),
/// with the digits from JSNumerics.
extension JSRuntime {
  mutating func installNumberPrototype(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "toExponential", 1, context, Self.numberPrototypeToExponential)
    defineMethod(prototype, "toFixed", 1, context, Self.numberPrototypeToFixed)
    defineMethod(prototype, "toLocaleString", 0, context, Self.numberPrototypeToLocaleString)
    defineMethod(prototype, "toPrecision", 1, context, Self.numberPrototypeToPrecision)
    defineMethod(prototype, "toString", 1, context, Self.numberPrototypeToString)
    defineMethod(prototype, "valueOf", 0, context, Self.numberPrototypeValueOf)
  }

  /// Number.prototype.toExponential ( fractionDigits ).
  ///
  /// ECMA-262 section 21.1.3.2: <https://tc39.es/ecma262/#sec-number.prototype.toexponential>
  static func numberPrototypeToExponential(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow)
    -> JSValue
  {
    let number = try runtime.thisNumberValue(call.this, "Number.prototype.toExponential")
    let argument = runtime.argument(call, 0)
    let digits = argument.isUndefined ? nil : try runtime.toNumber(argument)
    guard let text = JSNumerics.numberToExponential(number, fractionDigits: digits) else {
      throw runtime.makeError(.rangeError, "toExponential() argument must be between 0 and 100")
    }
    return .string(runtime.heap.makeString(text))
  }

  /// Number.prototype.toFixed ( fractionDigits ).
  ///
  /// ECMA-262 section 21.1.3.3: <https://tc39.es/ecma262/#sec-number.prototype.tofixed>
  static func numberPrototypeToFixed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let number = try runtime.thisNumberValue(call.this, "Number.prototype.toFixed")
    let digits = try runtime.toNumber(runtime.argument(call, 0))
    guard let text = JSNumerics.numberToFixed(number, fractionDigits: digits.isNaN ? 0 : digits)
    else {
      throw runtime.makeError(.rangeError, "toFixed() digits argument must be between 0 and 100")
    }
    return .string(runtime.heap.makeString(text))
  }

  /// Number.prototype.toLocaleString ( [ locales [ , options ] ] ), as
  /// ECMA-402 replaces it: through Intl.NumberFormat.
  ///
  /// ECMA-402 section 21.1.1: <https://tc39.es/ecma402/#sup-number.prototype.tolocalestring>
  static func numberPrototypeToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow)
    -> JSValue
  {
    let number = try runtime.thisNumberValue(call.this, "Number.prototype.toLocaleString")
    return try runtime.localeString(of: .number(number), call)
  }

  /// Number.prototype.toPrecision ( precision ).
  ///
  /// ECMA-262 section 21.1.3.5: <https://tc39.es/ecma262/#sec-number.prototype.toprecision>
  static func numberPrototypeToPrecision(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow)
    -> JSValue
  {
    let number = try runtime.thisNumberValue(call.this, "Number.prototype.toPrecision")
    let argument = runtime.argument(call, 0)
    let precision = argument.isUndefined ? nil : try runtime.toNumber(argument)
    guard let text = JSNumerics.numberToPrecision(number, precision: precision) else {
      throw runtime.makeError(.rangeError, "toPrecision() argument must be between 1 and 100")
    }
    return .string(runtime.heap.makeString(text))
  }

  /// Number.prototype.toString ( [ radix ] ).
  ///
  /// ECMA-262 section 21.1.3.6: <https://tc39.es/ecma262/#sec-number.prototype.tostring>
  static func numberPrototypeToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let number = try runtime.thisNumberValue(call.this, "Number.prototype.toString")
    let argument = runtime.argument(call, 0)
    let radix = argument.isUndefined ? 10 : toIntegerOrInfinity(try runtime.toNumber(argument))
    guard (2...36).contains(radix) else {
      throw runtime.makeError(.rangeError, "toString() radix must be between 2 and 36")
    }
    return .string(runtime.heap.makeString(JSNumerics.numberToString(number, radix: Int(radix))))
  }

  /// Number.prototype.valueOf ( ).
  ///
  /// ECMA-262 section 21.1.3.7: <https://tc39.es/ecma262/#sec-number.prototype.valueof>
  static func numberPrototypeValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .number(try runtime.thisNumberValue(call.this, "Number.prototype.valueOf"))
  }

  /// ThisNumberValue ( value ).
  ///
  /// ECMA-262 section 21.1.3.7.1: <https://tc39.es/ecma262/#sec-thisnumbervalue>
  mutating func thisNumberValue(_ value: JSValue, _ method: String) throws(JSThrow) -> Double {
    if let number = value.number ?? slotValue(of: value, .numberData)?.number { return number }
    throw makeError(.typeError, "\(method) requires that 'this' be a Number")
  }
}
