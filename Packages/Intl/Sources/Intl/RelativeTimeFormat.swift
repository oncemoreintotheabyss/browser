/// Intl.RelativeTimeFormat's formatting: an amount of a unit of time
/// before or after now, in a locale's CLDR relative time patterns, with the
/// number written as Intl.NumberFormat writes it by default.
public struct RelativeTimeFormat: Sendable {
  /// The data locale, without a Unicode extension.
  public let locale: String
  public let numberingSystem: String
  public let style: RelativeTimeFormatStyle
  public let numeric: RelativeTimeFormatNumeric

  public init(
    locale: String, numberingSystem: String, style: RelativeTimeFormatStyle,
    numeric: RelativeTimeFormatNumeric
  ) {
    self.locale = locale
    self.numberingSystem = numberingSystem
    self.style = style
    self.numeric = numeric
  }

  /// PartitionRelativeTimePattern ( relativeTimeFormat, value, unit ) for a
  /// finite value, given as a decimal (negative zero kept, as the past) and
  /// as Number::toString writes it, which picks a phrase such as
  /// "yesterday" when `numeric` is `auto`.
  ///
  /// ECMA-402 section 18.5.2: <https://tc39.es/ecma402/#sec-PartitionRelativeTimePattern>
  public func parts(of value: DecimalValue, written: String, unit: RelativeTimeUnit)
    -> [RelativeTimeFormatPart]
  {
    let kind = unit.rawValue + style.fieldSuffix
    let data = RelativeTimePatternData.standard
    if numeric == .auto, let phrase = data.pattern(locale: locale, kind: kind, field: written) {
      return [RelativeTimeFormatPart(type: .literal, value: phrase, unit: nil)]
    }
    let direction = value.isNegative ? "past" : "future"
    let magnitude = value.magnitude
    let category = pluralCategory(of: magnitude)
    let pattern =
      data.pattern(locale: locale, kind: kind, field: "\(direction)-\(category)")
      ?? data.pattern(locale: locale, kind: kind, field: "\(direction)-other") ?? "{0}"
    let number = partitionNumberPattern(.finite(magnitude), numberFormatOptions)
    return Self.makePartsList(pattern, unit: unit, number: number)
  }

  /// The options of the Intl.NumberFormat a RelativeTimeFormat makes for its
  /// locale: the decimal style with every option at its default.
  var numberFormatOptions: NumberFormatOptions {
    NumberFormatOptions(
      locale: locale, numberingSystem: numberingSystem, style: .decimal, signDisplay: .auto,
      grouping: .auto, digitOptions: NumberDigitOptions(roundingType: .fractionDigits))
  }

  /// ResolvePlural's category for a magnitude, as the Intl.PluralRules a
  /// RelativeTimeFormat makes for its locale selects it.
  func pluralCategory(of magnitude: DecimalValue) -> String {
    let digits = NumberDigitOptions(roundingType: .fractionDigits)
    let formatted = formatNumericToString(magnitude, digits).formatted
    guard let operands = PluralOperands(formatted: formatted) else { return "other" }
    return PluralRules.select(locale: locale, type: .cardinal, operands: operands)
  }

  /// MakePartsList ( pattern, unit, parts ): the pattern's text as literals,
  /// with the number's parts, each with the unit, for its `{0}`.
  ///
  /// ECMA-402 section 18.5.3: <https://tc39.es/ecma402/#sec-makepartslist>
  static func makePartsList(_ pattern: String, unit: RelativeTimeUnit, number: [NumberFormatPart])
    -> [RelativeTimeFormatPart]
  {
    var parts: [RelativeTimeFormatPart] = []
    var rest = Substring(pattern)
    while let placeholder = rest.firstRange(of: "{0}") {
      appendLiteral(rest[..<placeholder.lowerBound], to: &parts)
      parts += number.map { RelativeTimeFormatPart(type: $0.type, value: $0.value, unit: unit) }
      rest = rest[placeholder.upperBound...]
    }
    appendLiteral(rest, to: &parts)
    return parts
  }

  private static func appendLiteral(_ text: Substring, to parts: inout [RelativeTimeFormatPart]) {
    if !text.isEmpty {
      parts.append(RelativeTimeFormatPart(type: .literal, value: String(text), unit: nil))
    }
  }
}
