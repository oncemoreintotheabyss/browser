/// The writing of a duration's units through PartitionNumberPattern, which
/// shows the sign on the first unit written only.
struct DurationUnitWriter {
  let options: DurationFormatOptions
  let duration: DurationRecord
  /// Whether the next unit written still shows the duration's sign.
  private var signDisplayed = true

  init(options: DurationFormatOptions, duration: DurationRecord) {
    self.options = options
    self.duration = duration
  }

  /// Whether the unit after a unit is a fraction of it, so that the unit
  /// is written with the fraction and the rest are not written.
  func nextIsFraction(_ unit: DurationUnit) -> Bool {
    let units = DurationUnit.allCases
    guard unit == .seconds || unit == .milliseconds || unit == .microseconds,
      let index = units.firstIndex(of: unit)
    else { return false }
    return options.options(of: units[index + 1]).style == .fractional
  }

  /// A value with the units written as its fraction added:
  /// ComputeFractionalDigits, as an exact decimal.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-computefractionaldigits>
  func withFraction(_ value: DecimalValue) -> DecimalValue {
    var result = value
    var exponent = 3
    for unit in DurationUnit.allCases where options.options(of: unit).style == .fractional {
      result = result.addingSameSign(duration.value(of: unit).divided(byPowerOfTen: exponent))
      exponent += 3
    }
    return result
  }

  /// A unit written with its name, as Intl.NumberFormat's unit style does.
  mutating func unitParts(_ value: DecimalValue, unit: DurationUnit, fraction: Bool)
    -> [DurationFormatPart]
  {
    let display = UnitDisplay(rawValue: options.options(of: unit).style.rawValue) ?? .short
    let style = NumberStyle.unit(UnitFormatOptions(unit: unit.singular, display: display))
    let digits = fraction ? fractionDigits : NumberDigitOptions(roundingType: .fractionDigits)
    return parts(value, unit: unit, style: style, grouping: .auto, digits: digits)
  }

  /// FormatNumericUnits ( durationFormat, duration, firstNumericUnit,
  /// signDisplayed ): hours, minutes, and seconds from the first numeric
  /// one, as a clock.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-formatnumericunits>
  mutating func numericUnits(from first: DurationUnit) -> [DurationFormatPart] {
    let hours = duration.value(of: .hours)
    let minutes = duration.value(of: .minutes)
    let seconds = withFraction(duration.value(of: .seconds))
    let hoursShown = first == .hours && shows(hours, .hours)
    let secondsShown = shows(seconds, .seconds)
    let minutesShown =
      (first == .hours || first == .minutes)
      && (hoursShown && secondsShown || shows(minutes, .minutes))
    let clock = ClockPattern.of(locale: options.locale)
    var result: [DurationFormatPart] = []
    if hoursShown { result += numericParts(hours, unit: .hours) }
    if minutesShown {
      if hoursShown { result.append(Self.separator(clock.hourMinuteSeparator)) }
      result += numericParts(minutes, unit: .minutes)
    }
    if secondsShown {
      if minutesShown { result.append(Self.separator(clock.minuteSecondSeparator)) }
      result += numericParts(seconds, unit: .seconds)
    }
    return result
  }

  private func shows(_ value: DecimalValue, _ unit: DurationUnit) -> Bool {
    !value.isZero || options.options(of: unit).display == .always
  }

  private static func separator(_ text: String) -> DurationFormatPart {
    DurationFormatPart(type: .literal, value: text)
  }

  /// FormatNumericHours, FormatNumericMinutes, or FormatNumericSeconds,
  /// less the separator: a unit's digits alone, without grouping.
  private mutating func numericParts(_ value: DecimalValue, unit: DurationUnit)
    -> [DurationFormatPart]
  {
    var digits =
      unit == .seconds ? fractionDigits : NumberDigitOptions(roundingType: .fractionDigits)
    if options.options(of: unit).style == .twoDigit { digits.minimumIntegerDigits = 2 }
    return parts(value, unit: unit, style: .decimal, grouping: .never, digits: digits)
  }

  /// The digit options of a value with a fraction of a second: the
  /// fractional digits asked for, else up to nine, truncated.
  private var fractionDigits: NumberDigitOptions {
    NumberDigitOptions(
      minimumFractionDigits: options.fractionalDigits ?? 0,
      maximumFractionDigits: options.fractionalDigits ?? 9, roundingMode: .trunc,
      roundingType: .fractionDigits)
  }

  /// A value's pieces through PartitionNumberPattern, with the duration's
  /// sign if it is the first written.
  private mutating func parts(
    _ value: DecimalValue, unit: DurationUnit, style: NumberStyle, grouping: NumberGrouping,
    digits: NumberDigitOptions
  ) -> [DurationFormatPart] {
    var signed = value
    var signDisplay = NumberSignDisplay.auto
    if signDisplayed {
      signDisplayed = false
      if value.isZero && duration.isNegative { signed = value.signed(negative: true) }
    } else {
      signDisplay = .never
    }
    let numberOptions = NumberFormatOptions(
      locale: options.locale, numberingSystem: options.numberingSystem, style: style,
      signDisplay: signDisplay, grouping: grouping, digitOptions: digits)
    return partitionNumberPattern(.finite(signed), numberOptions).map {
      DurationFormatPart(type: $0.type, value: $0.value, unit: unit.singular)
    }
  }
}
