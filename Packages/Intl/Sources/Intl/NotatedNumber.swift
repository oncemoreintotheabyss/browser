/// A finite number written in its notation: scaled by ComputeExponent's
/// power of ten, rounded, and given the notation's pieces around its
/// digits, an exponent or a compact pattern's text.
///
/// ECMA-402 section 16.5.5, PartitionNotationSubPattern: <https://tc39.es/ecma402/#sec-partitionnotationsubpattern>
struct NotatedNumber {
  let exponent: Int
  /// The power of ten whose compact pattern the number is written in; nil
  /// for another notation, or for a number the compact notation leaves as
  /// it is.
  let compactPower: Int?
  /// The number scaled by `10^-exponent` and rounded.
  let result: FormattedNumeric

  init(_ value: DecimalValue, _ options: NumberFormatOptions) {
    let computed = Self.computeExponent(value, options)
    exponent = computed.exponent
    compactPower = computed.compactPower
    result = formatNumericToString(
      value.scaled(byPowerOfTen: -computed.exponent), options.digitOptions)
  }

  /// The digits PluralOperands reads for the plural form of a unit or a
  /// compact pattern: the rounded digits, with `c` and the exponent of a
  /// compact notation.
  var pluralText: String {
    compactPower == nil || exponent == 0 ? result.formatted : "\(result.formatted)c\(exponent)"
  }

  /// The pieces of the number, its digits' pieces given.
  func parts(digits: [NumberFormatPart], writer: NumberDigitsWriter) -> [NumberFormatPart] {
    let options = writer.options
    switch options.notation {
    case .compact(let display):
      guard let compactPower else { return digits }
      return compactParts(digits: digits, display: display, power: compactPower, options: options)
    case .engineering, .scientific:
      var parts = digits
      let symbols = writer.format.symbols
      parts.append(NumberFormatPart(type: .exponentSeparator, value: symbols.exponential))
      if exponent < 0 {
        parts.append(NumberFormatPart(type: .exponentMinusSign, value: symbols.minusSign))
      }
      let written = writer.transliterated(String(exponent.magnitude))
      parts.append(NumberFormatPart(type: .exponentInteger, value: written))
      return parts
    case .standard: return digits
    }
  }

  private func compactParts(
    digits: [NumberFormatPart], display: CompactDisplay, power: Int, options: NumberFormatOptions
  ) -> [NumberFormatPart] {
    let operands = PluralOperands(formatted: pluralText)
    let category =
      operands.map { PluralRules.select(locale: options.locale, type: .cardinal, operands: $0) }
      ?? "other"
    let pattern = CompactPatternData.standard.pattern(
      locale: options.locale, numberingSystem: options.numberingSystem, display: display,
      power: power, category: category)
    guard let pattern else { return digits }
    let text = CompactPattern(pattern)
    return AffixText.parts(Substring(text.prefix), type: .compact) + digits
      + AffixText.parts(Substring(text.suffix), type: .compact)
  }

  /// ComputeExponent ( numberFormat, x ): the power of ten a number is
  /// written by, moved up by one magnitude where rounding carries into
  /// another digit.
  ///
  /// ECMA-402 section 16.5.17: <https://tc39.es/ecma402/#sec-computeexponent>
  static func computeExponent(_ value: DecimalValue, _ options: NumberFormatOptions)
    -> NotationExponent
  {
    guard !value.isZero else { return NotationExponent(exponent: 0, compactPower: nil) }
    let magnitude = value.leadingMagnitude
    let first = NotationExponent(magnitude: magnitude, options)
    let rounded = formatNumericToString(
      value.scaled(byPowerOfTen: -first.exponent), options.digitOptions
    ).rounded
    if rounded.isZero || rounded.leadingMagnitude == magnitude - first.exponent { return first }
    return NotationExponent(magnitude: magnitude + 1, options)
  }
}

/// The exponent ComputeExponentForMagnitude gives a magnitude, with the
/// compact pattern's power of ten that gave it.
struct NotationExponent {
  let exponent: Int
  let compactPower: Int?

  init(exponent: Int, compactPower: Int?) {
    self.exponent = exponent
    self.compactPower = compactPower
  }

  /// ComputeExponentForMagnitude ( numberFormat, magnitude ).
  ///
  /// ECMA-402 section 16.5.18: <https://tc39.es/ecma402/#sec-computeexponentformagnitude>
  init(magnitude: Int, _ options: NumberFormatOptions) {
    switch options.notation {
    case .compact(let display):
      let power = min(magnitude, CompactPatternData.highestPower)
      let pattern = CompactPatternData.standard.pattern(
        locale: options.locale, numberingSystem: options.numberingSystem, display: display,
        power: power, category: "other")
      guard let pattern, pattern.contains(where: { $0 != "0" }) else {
        self.init(exponent: 0, compactPower: nil)
        return
      }
      let zeros = pattern.filter { $0 == "0" }.count
      self.init(exponent: power - zeros + 1, compactPower: power)
    case .engineering:
      let floored = magnitude >= 0 ? magnitude / 3 : -((2 - magnitude) / 3)
      self.init(exponent: floored * 3, compactPower: nil)
    case .scientific: self.init(exponent: magnitude, compactPower: nil)
    case .standard: self.init(exponent: 0, compactPower: nil)
    }
  }
}

/// A CLDR compact decimal pattern such as `0K` or `00 Mio'.'`: the text
/// before and after its zeros, with UTS 35's quoting taken out.
struct CompactPattern {
  let prefix: String
  let suffix: String

  init(_ pattern: String) {
    let positive = pattern.split(separator: ";", maxSplits: 1).first ?? ""
    let first = positive.firstIndex(of: "0") ?? positive.endIndex
    let last = positive.lastIndex(of: "0").map { positive.index(after: $0) } ?? positive.endIndex
    prefix = Self.unquoted(positive[..<first])
    suffix = Self.unquoted(positive[last...])
  }

  /// Text with its quotes taken out: `''` is a quote, and any other quote
  /// only starts or ends quoted text.
  static func unquoted(_ text: Substring) -> String {
    var result = ""
    var rest = text[...]
    while let character = rest.popFirst() {
      if character != "'" {
        result.append(character)
      } else if rest.first == "'" {
        result.append("'")
        rest = rest.dropFirst()
      }
    }
    return result
  }
}
