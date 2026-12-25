import Intl
import JSHeap

/// The style options of an Intl.NumberFormat as SetNumberFormatUnitOptions
/// reads them: the style, and the currency or unit it formats with.
struct NumberFormatUnitOptions {
  var style: String
  var currency: String?
  var currencyDisplay: String
  var currencySign: String
  var unit: String?
  var unitDisplay: String
}

extension JSRuntime {
  /// SetNumberFormatUnitOptions ( intlObj, options ).
  ///
  /// ECMA-402 section 16.1.3: <https://tc39.es/ecma402/#sec-setnumberformatunitoptions>
  mutating func numberFormatUnitOptions(_ options: JSObject) throws(JSThrow)
    -> NumberFormatUnitOptions
  {
    let styles = ["decimal", "percent", "currency", "unit"]
    let style = try stringOption(options, "style", allowed: styles) ?? "decimal"
    let currency = try stringOption(options, "currency")
    if let currency, !Self.isWellFormedCurrencyCode(currency) {
      throw makeError(.rangeError, "\(currency) is not a well-formed currency code")
    }
    if currency == nil, style == "currency" {
      throw makeError(.typeError, "The currency style needs a currency")
    }
    let currencyDisplays = ["code", "symbol", "narrowSymbol", "name"]
    let currencyDisplay =
      try stringOption(options, "currencyDisplay", allowed: currencyDisplays) ?? "symbol"
    let currencySign =
      try stringOption(options, "currencySign", allowed: ["standard", "accounting"]) ?? "standard"
    let unit = try stringOption(options, "unit")
    if let unit, !Self.isWellFormedUnitIdentifier(unit) {
      throw makeError(.rangeError, "\(unit) is not a well-formed unit identifier")
    }
    if unit == nil, style == "unit" {
      throw makeError(.typeError, "The unit style needs a unit")
    }
    let unitDisplay =
      try stringOption(options, "unitDisplay", allowed: ["short", "narrow", "long"]) ?? "short"
    return NumberFormatUnitOptions(
      style: style, currency: style == "currency" ? currency?.uppercased() : nil,
      currencyDisplay: currencyDisplay, currencySign: currencySign,
      unit: style == "unit" ? unit : nil, unitDisplay: unitDisplay)
  }

  /// IsWellFormedCurrencyCode ( currency ): three ASCII letters.
  ///
  /// ECMA-402 section 6.3.1: <https://tc39.es/ecma402/#sec-iswellformedcurrencycode>
  static func isWellFormedCurrencyCode(_ currency: String) -> Bool {
    currency.utf8.count == 3
      && currency.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
  }

  /// IsWellFormedUnitIdentifier ( unitIdentifier ): a sanctioned single
  /// unit, or two joined by `-per-`.
  ///
  /// ECMA-402 section 6.6.1: <https://tc39.es/ecma402/#sec-iswellformedunitidentifier>
  static func isWellFormedUnitIdentifier(_ unit: String) -> Bool {
    if SupportedValues.units.contains(unit) { return true }
    guard let range = unit.range(of: "-per-") else { return false }
    let numerator = String(unit[..<range.lowerBound])
    let denominator = String(unit[range.upperBound...])
    return SupportedValues.units.contains(numerator) && SupportedValues.units.contains(denominator)
  }

  /// GetBooleanOrStringNumberFormatOption ( options, "useGrouping",
  /// stringValues, fallback ), with the constructor's steps after it: the
  /// strings "true" and "false" are the fallback, true is "always", and
  /// nil is false.
  ///
  /// ECMA-402 section 16.5.2: <https://tc39.es/ecma402/#sec-getbooleanorstringnumberformatoption>
  mutating func useGroupingOption(_ options: JSObject, fallback: String) throws(JSThrow)
    -> String?
  {
    let value = try get(options, heap.propertyKey("useGrouping"), receiver: .object(options))
    if value.isUndefined { return fallback }
    if value == .true { return "always" }
    if !toBoolean(value) { return nil }
    let string = heap.repairedSwiftString(of: try toString(value))
    guard ["min2", "auto", "always", "true", "false"].contains(string) else {
      throw makeError(.rangeError, "\(string) is not a valid value for useGrouping")
    }
    return string == "true" || string == "false" ? fallback : string
  }
}
