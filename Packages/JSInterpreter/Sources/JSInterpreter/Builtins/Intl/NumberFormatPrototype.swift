import Foundation
import Intl
import JSHeap
import JSNumerics

/// Intl.NumberFormat.prototype's `format`, `formatToParts`, and
/// `resolvedOptions`.
extension JSRuntime {
  /// get Intl.NumberFormat.prototype.format: [[BoundFormat]], made the
  /// first time it is read.
  ///
  /// ECMA-402 section 16.3.3: <https://tc39.es/ecma402/#sec-intl.numberformat.prototype.format>
  static func numberFormatFormatGetter(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (numberFormat, _) = try runtime.thisNumberFormat(call, "format")
    let bound = runtime.boundFormat(of: numberFormat)
    if !bound.isUndefined { return bound }
    let function = runtime.makeClosure(
      .numberFormatFunction, length: 1, data: .object(numberFormat))
    runtime.setBoundFormat(function, of: numberFormat)
    return .object(function)
  }

  /// A Number Format Function: the NumberFormat it was made for formats its
  /// argument.
  ///
  /// ECMA-402 section 16.5.2: <https://tc39.es/ecma402/#sec-number-format-functions>
  static func numberFormatFunction(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let record = runtime.numberFormatRecord(of: call.data) else { return .undefined }
    let value = try runtime.toIntlMathematicalValue(runtime.argument(call, 0))
    let parts = partitionNumberPattern(value, record.formatOptions)
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// A Number's or a BigInt's `toLocaleString`: the value formatted by a
  /// NumberFormat made with the call's locales and options.
  ///
  /// ECMA-402 section 21.1.1: <https://tc39.es/ecma402/#sup-number.prototype.tolocalestring>
  mutating func localeString(of value: JSValue, _ call: HostCall) throws(JSThrow) -> JSValue {
    let record = try initializeNumberFormat(locales: argument(call, 0), options: argument(call, 1))
    let parts = partitionNumberPattern(try toIntlMathematicalValue(value), record.formatOptions)
    return .string(heap.makeString(parts.map(\.value).joined()))
  }

  /// Intl.NumberFormat.prototype.formatToParts ( value ).
  ///
  /// ECMA-402 section 16.3.4: <https://tc39.es/ecma402/#sec-intl.numberformat.prototype.formattoparts>
  static func numberFormatFormatToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, record) = try runtime.thisNumberFormat(call, "formatToParts")
    let value = try runtime.toIntlMathematicalValue(runtime.argument(call, 0))
    let parts = partitionNumberPattern(value, record.formatOptions)
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey("type"),
        .string(runtime.heap.makeString(part.type.rawValue)))
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey("value"), .string(runtime.heap.makeString(part.value)))
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// ToIntlMathematicalValue ( value ): a BigInt's or a numeric string's
  /// exact value, or a Number's.
  ///
  /// ECMA-402 section 15.5.16: <https://tc39.es/ecma402/#sec-tointlmathematicalvalue>
  mutating func toIntlMathematicalValue(_ value: JSValue) throws(JSThrow)
    -> IntlMathematicalValue
  {
    let primitive = try toPrimitive(value, preferring: .number)
    if let bigInt = primitive.bigInt {
      let text = bigIntToString(heap.value(of: bigInt))
      return DecimalValue(parsing: text).map { .finite($0) } ?? .nan
    }
    if let string = primitive.string {
      let text = heap.repairedSwiftString(of: string)
      if let exact = Self.exactDecimal(text) { return .finite(exact) }
    }
    let number = try toNumber(primitive)
    if number.isNaN { return .nan }
    if number.isInfinite { return .infinity(isNegative: number < 0) }
    let text = number == 0 && number.sign == .minus ? "-0" : JSNumerics.numberToString(number)
    return DecimalValue(parsing: text).map { .finite($0) } ?? .nan
  }

  /// A string's exact decimal value when it is a StrDecimalLiteral with
  /// digits on both sides of any point, without the rounding to a Number;
  /// nil for every other string, which ToNumber reads.
  static func exactDecimal(_ text: String) -> DecimalValue? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, !trimmed.contains("_") else { return nil }
    return DecimalValue(parsing: trimmed)
  }
}
