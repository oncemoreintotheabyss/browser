import JSHeap
import JSNumerics

/// The Number constructor and its properties (ECMA-262 sections 21.1.1 and
/// 21.1.2), and the global `parseFloat` and `parseInt` (19.2.4, 19.2.5),
/// which are also properties of Number.
extension JSRuntime {
  mutating func installNumberBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.numberPrototype
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.numberData.rawValue, values: [.number(0)]), of: prototype
    )
    let number = defineConstructor(
      "Number", 1, prototype: prototype, context, Self.numberConstructor)
    for (name, value) in [
      ("EPSILON", Double.ulpOfOne), ("MAX_SAFE_INTEGER", 9_007_199_254_740_991),
      ("MAX_VALUE", Double.greatestFiniteMagnitude),
      ("MIN_SAFE_INTEGER", -9_007_199_254_740_991), ("MIN_VALUE", Double.leastNonzeroMagnitude),
      ("NaN", Double.nan), ("NEGATIVE_INFINITY", -Double.infinity),
      ("POSITIVE_INFINITY", Double.infinity),
    ] {
      defineConstant(number, name, .number(value))
    }
    defineMethod(number, "isFinite", 1, context, Self.numberIsFinite)
    defineMethod(number, "isInteger", 1, context, Self.numberIsInteger)
    defineMethod(number, "isNaN", 1, context, Self.numberIsNaN)
    defineMethod(number, "isSafeInteger", 1, context, Self.numberIsSafeInteger)
    let global = context.realm.globalObject
    let parseFloat = defineMethod(global, "parseFloat", 1, context, Self.globalParseFloat)
    let parseInt = defineMethod(global, "parseInt", 2, context, Self.globalParseInt)
    defineBuiltinProperty(number, heap.propertyKey("parseFloat"), .object(parseFloat))
    defineBuiltinProperty(number, heap.propertyKey("parseInt"), .object(parseInt))
    installNumberPrototype(prototype, context)
  }

  /// Number ( value ).
  ///
  /// ECMA-262 section 21.1.1.1: <https://tc39.es/ecma262/#sec-number-constructor-number-value>
  static func numberConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var value = JSValue.number(0)
    if call.argumentCount > 0 {
      let numeric = try runtime.toNumeric(runtime.argument(call, 0))
      // A BigInt becomes the Number nearest its value.
      value = numeric.bigInt.map { .number(bigIntToNumber(runtime.heap.value(of: $0))) } ?? numeric
    }
    if call.newTarget.isUndefined { return value }
    let prototype = try runtime.prototype(from: call.newTarget) { $0.numberPrototype }
    return .object(runtime.makeObject(prototype: prototype, slots: .numberData, values: [value]))
  }

  /// Number.isFinite ( number ).
  static func numberIsFinite(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.argument(call, 0).number?.isFinite ?? false)
  }

  /// Number.isInteger ( number ): IsIntegralNumber.
  static func numberIsInteger(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.argument(call, 0).number.map(Self.isIntegral) ?? false)
  }

  /// Number.isNaN ( number ).
  static func numberIsNaN(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.argument(call, 0).number?.isNaN ?? false)
  }

  /// Number.isSafeInteger ( number ).
  static func numberIsSafeInteger(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let number = runtime.argument(call, 0).number, isIntegral(number) else {
      return .boolean(false)
    }
    return .boolean(abs(number) <= 9_007_199_254_740_991)
  }

  /// IsIntegralNumber ( argument ).
  static func isIntegral(_ number: Double) -> Bool {
    number.isFinite && number.rounded(.towardZero) == number
  }

  /// parseFloat ( string ).
  static func globalParseFloat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let string = try runtime.toString(runtime.argument(call, 0))
    return .number(JSNumerics.parseFloat(runtime.heap.codeUnits(of: string)))
  }

  /// parseInt ( string, radix ).
  static func globalParseInt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let string = try runtime.toString(runtime.argument(call, 0))
    let radix = toInt32(try runtime.toNumber(runtime.argument(call, 1)))
    return .number(JSNumerics.parseInt(runtime.heap.codeUnits(of: string), radix: radix))
  }
}
