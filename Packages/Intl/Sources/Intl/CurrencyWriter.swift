/// How the currency style writes the currency beside a number: the pattern
/// it takes, the code or symbol in the pattern's `¤`, UTS 35's currency
/// spacing, and the currency's name beside the number for
/// `currencyDisplay: "name"`.
///
/// UTS 35 part 3, Currencies: <https://www.unicode.org/reports/tr35/tr35-numbers.html#Currencies>
struct CurrencyWriter {
  let currency: CurrencyFormatOptions
  let locale: String
  let format: LocaleCurrencyFormat

  /// The writer of a currency-style format, or nil for another style.
  init?(options: NumberFormatOptions) {
    guard case .currency(let currency) = options.style else { return nil }
    self.currency = currency
    locale = options.locale
    format = LocaleCurrencyFormat.of(
      locale: options.locale, numberingSystem: options.numberingSystem)
  }

  /// The standard or accounting currency pattern, or nil where the name
  /// goes beside a number written by the decimal pattern.
  var patternText: String? {
    if currency.display == .name { return nil }
    return currency.sign == .accounting ? format.accountingPattern : format.standardPattern
  }

  /// What the pattern's `¤` is written as.
  var symbol: String {
    switch currency.display {
    case .code, .name: currency.code
    case .narrowSymbol: CurrencyNames.narrowSymbol(of: currency.code, locale: locale)
    case .symbol: CurrencyNames.symbol(of: currency.code, locale: locale)
    }
  }

  /// The pieces of a number written by the pattern, with the currency's
  /// spacing or its name. `formatted` is FormatNumericToString's string of a
  /// finite number, which chooses the name's plural form.
  func parts(of number: AffixedNumber, formatted: String?) -> [NumberFormatPart] {
    if currency.display == .name { return named(number.joined, formatted: formatted) }
    return spaced(number)
  }

  /// The pieces with the locale's text between a currency next to the digits
  /// and the digits, where the currency's character beside them is not a
  /// symbol or a separator.
  private func spaced(_ number: AffixedNumber) -> [NumberFormatPart] {
    var spaced = number
    let between = NumberFormatPart(type: .literal, value: format.insertBetween)
    if let before = number.prefix.last, before.type == .currency,
      Self.needsSpace(before.value.unicodeScalars.last),
      Self.isDigit(number.number.first?.value.unicodeScalars.first)
    {
      spaced.prefix.append(between)
    }
    if let after = number.suffix.first, after.type == .currency,
      Self.needsSpace(after.value.unicodeScalars.first),
      Self.isDigit(number.number.last?.value.unicodeScalars.last)
    {
      spaced.suffix.insert(between, at: 0)
    }
    return spaced.joined
  }

  /// Whether a currency's character beside the digits is UTS 35's
  /// `[[:^S:]&[:^Z:]]`: not a symbol and not a separator.
  private static func needsSpace(_ scalar: Unicode.Scalar?) -> Bool {
    guard let scalar else { return false }
    switch scalar.properties.generalCategory {
    case .currencySymbol, .lineSeparator, .mathSymbol, .modifierSymbol, .otherSymbol,
      .paragraphSeparator, .spaceSeparator:
      return false
    default: return true
    }
  }

  /// Whether a character beside the currency is UTS 35's `[:digit:]`.
  private static func isDigit(_ scalar: Unicode.Scalar?) -> Bool {
    scalar?.properties.generalCategory == .decimalNumber
  }

  /// The number's pieces put beside the currency's name for the number's
  /// plural category by the locale's unit pattern.
  private func named(_ number: [NumberFormatPart], formatted: String?) -> [NumberFormatPart] {
    let operands = formatted.flatMap(PluralOperands.init(formatted:))
    let category =
      operands.map { PluralRules.select(locale: locale, type: .cardinal, operands: $0) } ?? "other"
    let name = CurrencyNames.pluralName(of: currency.code, locale: locale, category: category)
    let pattern = format.unitPattern(category)
    var parts: [NumberFormatPart] = []
    var literal = ""
    var index = pattern.startIndex
    while index < pattern.endIndex {
      let placeholder = pattern[index...].prefix(3)
      guard placeholder == "{0}" || placeholder == "{1}" else {
        literal.append(pattern[index])
        index = pattern.index(after: index)
        continue
      }
      if !literal.isEmpty { parts.append(NumberFormatPart(type: .literal, value: literal)) }
      literal = ""
      parts += placeholder == "{0}" ? number : [NumberFormatPart(type: .currency, value: name)]
      index = placeholder.endIndex
    }
    if !literal.isEmpty { parts.append(NumberFormatPart(type: .literal, value: literal)) }
    return parts
  }
}
