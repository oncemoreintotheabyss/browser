/// PartitionNumberPattern ( numberFormat, x ): a number written as the
/// pieces of the locale's pattern for its style, notation, and sign.
///
/// ECMA-402 section 16.5.4: <https://tc39.es/ecma402/#sec-partitionnumberpattern>
public func partitionNumberPattern(_ value: IntlMathematicalValue, _ options: NumberFormatOptions)
  -> [NumberFormatPart]
{
  let format = LocaleNumberFormat.of(
    locale: options.locale, numberingSystem: options.numberingSystem)
  let currency = CurrencyWriter(options: options)
  let pattern = NumberPattern(parsing: patternText(options, format, currency))
  var rounded = value
  var notated: NotatedNumber?
  var number: [NumberFormatPart]
  switch value {
  case .nan: number = [NumberFormatPart(type: .nan, value: format.symbols.nan)]
  case .infinity: number = [NumberFormatPart(type: .infinity, value: format.symbols.infinity)]
  case .finite(let decimal):
    let scaled = options.style == .percent ? decimal.scaled(byPowerOfTen: 2) : decimal
    let written = NotatedNumber(scaled, options)
    rounded = .finite(written.result.rounded)
    notated = written
    let writer = NumberDigitsWriter(format: format, pattern: pattern, options: options)
    number = written.parts(digits: writer.parts(of: written.result.formatted), writer: writer)
  }
  let affixes =
    switch options.signDisplay.sign(of: rounded) {
    case .minus: pattern.negative
    case .none: pattern.positive
    case .plus: pattern.plus
    }
  let symbols = AffixSymbols(numberSymbols: format.symbols, currency: currency?.symbol ?? "")
  let parts = AffixedNumber(
    prefix: affixParts(affixes.prefix, symbols), number: number,
    suffix: affixParts(affixes.suffix, symbols))
  if let currency { return currency.parts(of: parts, formatted: notated?.pluralText) }
  if let unit = UnitWriter(options: options) {
    return unit.parts(of: parts.joined, pluralText: notated?.pluralText)
  }
  return parts.joined
}

/// The pattern a style writes numbers by: its standard pattern, or for the
/// currency style its standard or accounting pattern, or the decimal pattern
/// when the name goes beside the number.
private func patternText(
  _ options: NumberFormatOptions, _ format: LocaleNumberFormat, _ currency: CurrencyWriter?
) -> String {
  if options.style == .percent { return format.percentPattern }
  return currency?.patternText ?? format.decimalPattern
}

/// What an affix's signs and currency are written with.
private struct AffixSymbols {
  let numberSymbols: NumberSymbols
  /// The currency's code or symbol; empty where there is none.
  let currency: String
}

/// The pieces of an affix, each sign the locale's symbol.
private func affixParts(_ affix: [NumberPattern.AffixPart], _ symbols: AffixSymbols)
  -> [NumberFormatPart]
{
  affix.map { part in
    switch part {
    case .currency: NumberFormatPart(type: .currency, value: symbols.currency)
    case .literal(let text): NumberFormatPart(type: .literal, value: text)
    case .minusSign: NumberFormatPart(type: .minusSign, value: symbols.numberSymbols.minusSign)
    case .percentSign:
      NumberFormatPart(type: .percentSign, value: symbols.numberSymbols.percentSign)
    case .plusSign: NumberFormatPart(type: .plusSign, value: symbols.numberSymbols.plusSign)
    }
  }
}

/// A number's pieces between the pieces of its prefix and suffix.
struct AffixedNumber {
  var prefix: [NumberFormatPart]
  var number: [NumberFormatPart]
  var suffix: [NumberFormatPart]

  var joined: [NumberFormatPart] { prefix + number + suffix }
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
  func transliterated(_ digits: String) -> String {
    guard let systemDigits = NumberingSystems.digits(of: options.numberingSystem) else {
      return digits
    }
    return String(digits.map { $0.wholeNumberValue.map { systemDigits[$0] } ?? $0 })
  }
}
