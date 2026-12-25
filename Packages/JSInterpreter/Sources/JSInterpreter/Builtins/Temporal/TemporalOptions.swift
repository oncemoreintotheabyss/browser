import JSHeap

/// What a unit-valued option holds when it is present.
enum TemporalUnitChoice: Equatable {
  case auto
  case unit(TemporalUnit)
}

/// Reading the options objects Temporal's methods take.
extension JSRuntime {
  /// GetOptionsObject: the options object, nil for undefined, and a
  /// TypeError for anything else.
  ///
  /// Temporal section 13.3: <https://tc39.es/proposal-temporal/#sec-getoptionsobject>
  mutating func temporalOptions(_ value: JSValue) throws(JSThrow) -> JSObject? {
    if value.isUndefined { return nil }
    guard let object = value.object else {
      throw makeError(.typeError, "The options must be an object or undefined")
    }
    return object
  }

  /// GetOption for a string option: nil when absent, a RangeError for a
  /// string outside `allowed`.
  ///
  /// Temporal section 13.4: <https://tc39.es/proposal-temporal/#sec-getoption>
  mutating func temporalStringOption(_ options: JSObject?, _ name: String, allowed: [String])
    throws(JSThrow) -> String?
  {
    try stringOption(options, name, allowed: allowed)
  }

  /// GetOption ( options, property, string, values, undefined ): nil when
  /// absent, a RangeError for a string outside `allowed` when there is a
  /// list. Temporal's options and ECMA-402's share it.
  ///
  /// ECMA-402 section 9.2.12: <https://tc39.es/ecma402/#sec-getoption>
  mutating func stringOption(_ options: JSObject?, _ name: String, allowed: [String]? = nil)
    throws(JSThrow) -> String?
  {
    guard let options else { return nil }
    let value = try get(options, heap.propertyKey(name), receiver: .object(options))
    if value.isUndefined { return nil }
    let string = heap.repairedSwiftString(of: try toString(value))
    if let allowed, !allowed.contains(string) {
      throw makeError(.rangeError, "\(string) is not a valid value for \(name)")
    }
    return string
  }

  /// GetTemporalFractionalSecondDigitsOption: nil for "auto", otherwise
  /// 0 through 9.
  ///
  /// Temporal section 13.15: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalfractionalseconddigitsoption>
  mutating func fractionalSecondDigits(_ options: JSObject?) throws(JSThrow) -> Int? {
    guard let options else { return nil }
    let key = heap.propertyKey("fractionalSecondDigits")
    let value = try get(options, key, receiver: .object(options))
    if value.isUndefined { return nil }
    guard let number = value.number else {
      guard heap.repairedSwiftString(of: try toString(value)) == "auto" else {
        throw makeError(.rangeError, "fractionalSecondDigits must be auto or 0 through 9")
      }
      return nil
    }
    let digits = number.rounded(.down)
    guard number.isFinite, digits >= 0, digits <= 9 else {
      throw makeError(.rangeError, "fractionalSecondDigits must be auto or 0 through 9")
    }
    return Int(digits)
  }

  /// GetRoundingModeOption.
  ///
  /// Temporal section 13.8: <https://tc39.es/proposal-temporal/#sec-temporal-getroundingmodeoption>
  mutating func roundingMode(_ options: JSObject?, fallback: RoundingMode) throws(JSThrow)
    -> RoundingMode
  {
    let allowed = RoundingMode.allCases.map(\.rawValue)
    let name = try temporalStringOption(options, "roundingMode", allowed: allowed)
    return name.flatMap(RoundingMode.init(rawValue:)) ?? fallback
  }

  /// GetRoundingIncrementOption: an integer from 1 to 10^9, 1 when absent.
  ///
  /// Temporal section 13.10: <https://tc39.es/proposal-temporal/#sec-temporal-getroundingincrementoption>
  mutating func roundingIncrement(_ options: JSObject?) throws(JSThrow) -> Int128 {
    guard let options else { return 1 }
    let key = heap.propertyKey("roundingIncrement")
    let value = try get(options, key, receiver: .object(options))
    if value.isUndefined { return 1 }
    let number = try toNumber(value).rounded(.towardZero)
    guard number.isFinite, number >= 1, number <= 1_000_000_000 else {
      throw makeError(.rangeError, "roundingIncrement must be an integer from 1 to 10^9")
    }
    return Int128(number)
  }

  /// GetTemporalUnitValuedOption: nil when absent, "auto", or a unit by
  /// its singular or plural name.
  ///
  /// Temporal section 13.17: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalunitvaluedoption>
  mutating func unitOption(_ options: JSObject?, _ name: String) throws(JSThrow)
    -> TemporalUnitChoice?
  {
    let allowed = ["auto"] + TemporalUnit.allCases.flatMap { [$0.name, $0.name + "s"] }
    guard let value = try temporalStringOption(options, name, allowed: allowed) else {
      return nil
    }
    guard let unit = TemporalUnit(name: value) else { return .auto }
    return .unit(unit)
  }
}
