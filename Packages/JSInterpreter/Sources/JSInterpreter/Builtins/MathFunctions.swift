import Foundation
import JSHeap
import JSNumerics

/// The Math functions past the few the language needed first (ECMA-262
/// section 21.3.2), on the C library's implementations.
extension JSRuntime {
  mutating func installMathFunctions(_ math: JSObject, _ context: RealmContext) {
    for (name, function) in Self.unaryMathFunctions {
      defineMethod(math, name, 1, context, Self.unary(function))
    }
    defineMethod(math, "atan2", 2, context, Self.binary { Foundation.atan2($0, $1) })
    defineMethod(math, "clz32", 1, context, Self.mathClz32)
    defineMethod(math, "hypot", 2, context, Self.mathHypot)
    defineMethod(math, "imul", 2, context, Self.mathImul)
    defineMethod(math, "random", 0, context, Self.mathRandom)
    defineMethod(math, "sumPrecise", 1, context, Self.mathSumPrecise)
  }

  /// The functions of one Number, alphabetized.
  static let unaryMathFunctions: [(String, @Sendable (Double) -> Double)] = [
    ("acos", { Foundation.acos($0) }), ("acosh", { Foundation.acosh($0) }),
    ("asin", { Foundation.asin($0) }), ("asinh", { Foundation.asinh($0) }),
    ("atan", { Foundation.atan($0) }), ("atanh", { Foundation.atanh($0) }),
    ("cbrt", { Foundation.cbrt($0) }), ("cos", { Foundation.cos($0) }),
    ("cosh", { Foundation.cosh($0) }), ("exp", { Foundation.exp($0) }),
    ("expm1", { Foundation.expm1($0) }), ("f16round", { Double(Float16($0)) }),
    ("fround", { Double(Float($0)) }), ("log", { Foundation.log($0) }),
    ("log10", { Foundation.log10($0) }), ("log1p", { Foundation.log1p($0) }),
    ("log2", { Foundation.log2($0) }), ("sign", { $0.isNaN || $0 == 0 ? $0 : ($0 > 0 ? 1 : -1) }),
    ("sin", { Foundation.sin($0) }), ("sinh", { Foundation.sinh($0) }),
    ("tan", { Foundation.tan($0) }), ("tanh", { Foundation.tanh($0) }),
  ]

  /// A Math function of two arguments, each after ToNumber in order.
  static func binary(_ operation: @escaping (Double, Double) -> Double) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let first = try runtime.toNumber(runtime.argument(call, 0))
      let second = try runtime.toNumber(runtime.argument(call, 1))
      return .number(operation(first, second))
    }
  }

  /// Math.clz32 ( x ).
  static func mathClz32(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let number = toUInt32(try runtime.toNumber(runtime.argument(call, 0)))
    return .number(Double(number.leadingZeroBitCount))
  }

  /// Math.imul ( x, y ).
  static func mathImul(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let first = toUInt32(try runtime.toNumber(runtime.argument(call, 0)))
    let second = toUInt32(try runtime.toNumber(runtime.argument(call, 1)))
    return .number(Double(Int32(bitPattern: first &* second)))
  }

  /// Math.hypot ( ...args ): every argument converted first, then an
  /// infinity wins over NaN.
  ///
  /// ECMA-262 section 21.3.2.18: <https://tc39.es/ecma262/#sec-math.hypot>
  static func mathHypot(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    var numbers: [Double] = []
    for argument in runtime.arguments(call) { numbers.append(try runtime.toNumber(argument)) }
    if numbers.contains(where: \.isInfinite) { return .number(.infinity) }
    if numbers.contains(where: \.isNaN) { return .number(.nan) }
    let largest = numbers.map(abs).max() ?? 0
    guard largest > 0 else { return .number(0) }
    let sum = numbers.reduce(0) { $0 + ($1 / largest) * ($1 / largest) }
    return .number(largest * sum.squareRoot())
  }

  /// Math.random ( ).
  static func mathRandom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .number(Double.random(in: 0..<1))
  }
}
