/// What FormatNumericToString gives: the number rounded, and its digits
/// written in ASCII without a sign.
public struct FormattedNumeric: Hashable, Sendable {
  /// The rounded number, with the sign of the number formatted.
  public let rounded: DecimalValue
  /// The rounded number's magnitude in ASCII digits, with a `.` before any
  /// fraction digits.
  public let formatted: String
}

/// FormatNumericToString ( intlObject, x ): rounds a number by its digit
/// options and writes its magnitude.
///
/// ECMA-402 section 15.5.3: <https://tc39.es/ecma402/#sec-formatnumberstring>
public func formatNumericToString(_ value: DecimalValue, _ options: NumberDigitOptions)
  -> FormattedNumeric
{
  let mode = options.roundingMode.unsigned(isNegative: value.isNegative)
  let result = RawFormat(value.magnitude, options, mode: mode)
  var string = result.formatted
  if options.trailingZeroDisplay == .stripIfInteger, result.rounded.isInteger,
    let point = string.firstIndex(of: ".")
  {
    string = String(string[..<point])
  }
  if result.integerDigitsCount < options.minimumIntegerDigits {
    string = zeros(options.minimumIntegerDigits - result.integerDigitsCount) + string
  }
  return FormattedNumeric(
    rounded: result.rounded.signed(negative: value.isNegative), formatted: string)
}

/// The record ToRawPrecision and ToRawFixed return.
struct RawFormat {
  var formatted: String
  var rounded: DecimalValue
  var integerDigitsCount: Int
  var roundingMagnitude: Int

  /// The result of rounding a magnitude by the options' rounding type,
  /// choosing between the two results for `morePrecision` and
  /// `lessPrecision`.
  init(_ magnitude: DecimalValue, _ options: NumberDigitOptions, mode: UnsignedRoundingMode) {
    let significant = {
      RawFormat(
        precision: magnitude, minimum: options.minimumSignificantDigits,
        maximum: options.maximumSignificantDigits, mode: mode)
    }
    let fixed = {
      RawFormat(
        fixed: magnitude, minimum: options.minimumFractionDigits,
        maximum: options.maximumFractionDigits, increment: options.roundingIncrement, mode: mode)
    }
    switch options.roundingType {
    case .fractionDigits: self = fixed()
    case .significantDigits: self = significant()
    case .lessPrecision, .morePrecision:
      let significantResult = significant()
      let fixedResult = fixed()
      let significantIsMorePrecise =
        significantResult.roundingMagnitude <= fixedResult.roundingMagnitude
      let wantsMorePrecision = options.roundingType == .morePrecision
      self = significantIsMorePrecise == wantsMorePrecision ? significantResult : fixedResult
    }
  }

  /// ToRawPrecision ( x, minPrecision, maxPrecision, unsignedRoundingMode ).
  ///
  /// ECMA-402 section 15.5.8: <https://tc39.es/ecma402/#sec-torawprecision>
  init(precision value: DecimalValue, minimum: Int, maximum: Int, mode: UnsignedRoundingMode) {
    var leading = 0
    var digits = zeros(maximum)
    rounded = value
    if !value.isZero {
      leading = value.leadingMagnitude
      rounded = value.rounded(toMultipleOf: 1, atMagnitude: leading - maximum + 1, mode: mode)
      leading = rounded.leadingMagnitude
      digits = rounded.integerDigits(atMagnitude: leading - maximum + 1)
    }
    if leading >= maximum - 1 {
      formatted = digits + zeros(leading - maximum + 1)
      integerDigitsCount = leading + 1
    } else if leading >= 0 {
      let integerPart = digits.prefix(leading + 1)
      formatted = String(integerPart) + "." + String(digits.dropFirst(leading + 1))
      integerDigitsCount = leading + 1
    } else {
      formatted = "0." + zeros(-(leading + 1)) + digits
      integerDigitsCount = 1
    }
    formatted = trimmingTrailingZeros(formatted, upTo: maximum - minimum)
    roundingMagnitude = leading - maximum + 1
  }

  /// ToRawFixed ( x, minFraction, maxFraction, roundingIncrement,
  /// unsignedRoundingMode ).
  ///
  /// ECMA-402 section 15.5.9: <https://tc39.es/ecma402/#sec-torawfixed>
  init(
    fixed value: DecimalValue, minimum: Int, maximum: Int, increment: Int,
    mode: UnsignedRoundingMode
  ) {
    rounded = value.rounded(toMultipleOf: increment, atMagnitude: -maximum, mode: mode)
    var digits = rounded.integerDigits(atMagnitude: -maximum)
    integerDigitsCount = digits.count
    if maximum != 0 {
      if digits.count <= maximum { digits = zeros(maximum + 1 - digits.count) + digits }
      let integerPart = digits.prefix(digits.count - maximum)
      digits = String(integerPart) + "." + String(digits.suffix(maximum))
      integerDigitsCount = integerPart.count
    }
    formatted = trimmingTrailingZeros(digits, upTo: maximum - minimum)
    roundingMagnitude = -maximum
  }
}

/// The digits without up to `cut` trailing zeros of their fraction, and
/// without a `.` left last.
private func trimmingTrailingZeros(_ digits: String, upTo cut: Int) -> String {
  guard digits.contains(".") else { return digits }
  var result = digits
  var remaining = cut
  while remaining > 0, result.last == "0" {
    result.removeLast()
    remaining -= 1
  }
  if result.last == "." { result.removeLast() }
  return result
}

private func zeros(_ count: Int) -> String {
  String(repeating: "0", count: max(count, 0))
}
