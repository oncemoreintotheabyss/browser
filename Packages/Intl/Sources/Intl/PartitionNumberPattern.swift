/// PartitionNumberPattern ( numberFormat, x ): a number written as the
/// pieces of the locale's pattern for its style and sign, for the standard
/// notation.
///
/// ECMA-402 section 16.5.4: <https://tc39.es/ecma402/#sec-partitionnumberpattern>
public func partitionNumberPattern(_ value: IntlMathematicalValue, _ options: NumberFormatOptions)
  -> [NumberFormatPart]
{
  let format = LocaleNumberFormat.of(
    locale: options.locale, numberingSystem: options.numberingSystem)
  let pattern = NumberPattern(
    parsing: options.style == .percent ? format.percentPattern : format.decimalPattern)
  var rounded = value
  var number: [NumberFormatPart]
  switch value {
  case .nan: number = [NumberFormatPart(type: .nan, value: format.symbols.nan)]
  case .infinity: number = [NumberFormatPart(type: .infinity, value: format.symbols.infinity)]
  case .finite(let decimal):
    let scaled = options.style == .percent ? decimal.scaled(byPowerOfTen: 2) : decimal
    let result = formatNumericToString(scaled, options.digitOptions)
    rounded = .finite(result.rounded)
    let writer = NumberDigitsWriter(format: format, pattern: pattern, options: options)
    number = writer.parts(of: result.formatted)
  }
  let affixes =
    switch options.signDisplay.sign(of: rounded) {
    case .minus: pattern.negative
    case .none: pattern.positive
    case .plus: pattern.plus
    }
  return affixParts(affixes.prefix, format.symbols) + number
    + affixParts(affixes.suffix, format.symbols)
}

/// The pieces of an affix, each sign the locale's symbol.
private func affixParts(_ affix: [NumberPattern.AffixPart], _ symbols: NumberSymbols)
  -> [NumberFormatPart]
{
  affix.map { part in
    switch part {
    case .literal(let text): NumberFormatPart(type: .literal, value: text)
    case .minusSign: NumberFormatPart(type: .minusSign, value: symbols.minusSign)
    case .percentSign: NumberFormatPart(type: .percentSign, value: symbols.percentSign)
    case .plusSign: NumberFormatPart(type: .plusSign, value: symbols.plusSign)
    }
  }
}

/// PartitionNotationSubPattern's writing of a finite number's digits: the
/// numbering system's digits, split into groups and a fraction with the
/// locale's separators.
///
/// ECMA-402 section 16.5.5: <https://tc39.es/ecma402/#sec-partitionnotationsubpattern>
struct NumberDigitsWriter {
  let format: LocaleNumberFormat
  /// The pattern whose grouping sizes the integer is split by.
  let pattern: NumberPattern
  let options: NumberFormatOptions

  /// The pieces of a magnitude FormatNumericToString wrote in ASCII digits.
  func parts(of formatted: String) -> [NumberFormatPart] {
    let pieces = formatted.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
    let groups = pattern.groups(
      of: String(pieces[0]), grouping: options.grouping,
      minimumGroupingDigits: format.minimumGroupingDigits)
    var parts: [NumberFormatPart] = []
    for group in groups {
      if !parts.isEmpty {
        parts.append(NumberFormatPart(type: .group, value: format.symbols.group))
      }
      parts.append(NumberFormatPart(type: .integer, value: transliterated(group)))
    }
    if pieces.count == 2 {
      parts.append(NumberFormatPart(type: .decimal, value: format.symbols.decimal))
      parts.append(NumberFormatPart(type: .fraction, value: transliterated(String(pieces[1]))))
    }
    return parts
  }

  /// ASCII digits written in the numbering system's digits, when it has a
  /// digit for each of 0 to 9.
  private func transliterated(_ digits: String) -> String {
    guard let systemDigits = NumberingSystems.digits(of: options.numberingSystem) else {
      return digits
    }
    return String(digits.map { $0.wholeNumberValue.map { systemDigits[$0] } ?? $0 })
  }
}
