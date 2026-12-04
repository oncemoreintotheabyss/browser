import Foundation
import JSHeap

/// The Math object (ECMA-262 section 21.3) and the global number predicates
/// (19.2.2, 19.2.3).
extension JSRuntime {
  mutating func installMathBuiltins(_ context: inout RealmContext) {
    let math = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey("Math"), .object(math))
    defineToStringTag(math, "Math")
    for (name, value) in [
      ("E", M_E), ("LN10", M_LN10), ("LN2", M_LN2), ("LOG10E", M_LOG10E), ("LOG2E", M_LOG2E),
      ("PI", Double.pi), ("SQRT1_2", 0.5.squareRoot()), ("SQRT2", 2.0.squareRoot()),
    ] {
      defineConstant(math, name, .number(value))
    }
    installMathFunctions(math, context)
    defineMethod(math, "abs", 1, context, Self.unary { abs($0) })
    defineMethod(math, "ceil", 1, context, Self.unary { $0.rounded(.up) })
    defineMethod(math, "floor", 1, context, Self.unary { $0.rounded(.down) })
    defineMethod(math, "sqrt", 1, context, Self.unary { $0.squareRoot() })
    defineMethod(math, "trunc", 1, context, Self.unary { $0.rounded(.towardZero) })
    defineMethod(math, "round", 1, context, Self.unary(Self.round))
    defineMethod(math, "max", 2, context, Self.mathMax)
    defineMethod(math, "min", 2, context, Self.mathMin)
    defineMethod(math, "pow", 2, context, Self.mathPow)
    defineMethod(context.realm.globalObject, "isFinite", 1, context, Self.isFinite)
    defineMethod(context.realm.globalObject, "isNaN", 1, context, Self.isNaN)
  }

  /// isNaN ( number ).
  static func isNaN(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .boolean(try runtime.toNumber(runtime.argument(call, 0)).isNaN)
  }

  /// isFinite ( number ).
  static func isFinite(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .boolean(try runtime.toNumber(runtime.argument(call, 0)).isFinite)
  }

  /// A Math function of one argument after ToNumber.
  static func unary(_ operation: @escaping (Double) -> Double) -> HostFunction {
    { (runtime: inout JSRuntime, call: HostCall) throws(JSThrow) -> JSValue in
      .number(operation(try runtime.toNumber(runtime.argument(call, 0))))
    }
  }

  static func mathMax(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try extremum(&runtime, call, isMaximum: true)
  }

  static func mathMin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    try extremum(&runtime, call, isMaximum: false)
  }

  /// Math.round ( x ): the nearest integer, halves toward +∞, keeping -0.
  ///
  /// ECMA-262 section 21.3.2.28: <https://tc39.es/ecma262/#sec-math.round>
  static func round(_ number: Double) -> Double {
    if !number.isFinite || number == number.rounded(.towardZero) { return number }
    if number < 0, number >= -0.5 { return -0.0 }
    let floor = number.rounded(.down)
    return number - floor >= 0.5 ? floor + 1 : floor
  }

  /// Math.max and Math.min: every argument is converted, then NaN wins, and
  /// +0 is larger than -0.
  ///
  /// ECMA-262 section 21.3.2.24: <https://tc39.es/ecma262/#sec-math.max>
  static func extremum(_ runtime: inout JSRuntime, _ call: HostCall, isMaximum: Bool)
    throws(JSThrow) -> JSValue
  {
    var numbers: [Double] = []
    for argument in runtime.arguments(call) { numbers.append(try runtime.toNumber(argument)) }
    var result = isMaximum ? -Double.infinity : Double.infinity
    for number in numbers {
      if number.isNaN { return .number(.nan) }
      let isBetter =
        isMaximum
        ? number > result || (number == 0 && result == 0 && result.sign == .minus)
        : number < result || (number == 0 && result == 0 && number.sign == .minus)
      if isBetter { result = number }
    }
    return .number(result)
  }

  static func mathPow(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let base = try runtime.toNumber(runtime.argument(call, 0))
    let exponent = try runtime.toNumber(runtime.argument(call, 1))
    return .number(exponentiate(base, exponent))
  }
}
