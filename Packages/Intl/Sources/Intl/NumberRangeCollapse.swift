/// CollapseNumberRange ( numberFormat, result ): two numbers put into the
/// locale's range pattern, sharing what both write the same, as ICU's
/// default collapsing does. A unit both write the same is shared; then a
/// sign, currency, percent sign, or compact abbreviation both write the
/// same is shared when it is longer than one character, so `$3 – $5` but
/// `+$2.90–3.10`. Where anything is repeated, the range separator is
/// spaced.
///
/// ECMA-402 section 16.5.21: <https://tc39.es/ecma402/#sec-collapsenumberrange>
struct NumberRangeCollapse {
  /// The locale's range pattern, such as `{0}–{1}`.
  let pattern: String

  func parts(start: [NumberFormatPart], end: [NumberFormatPart]) -> [NumberRangePart] {
    let first = RangeEnd(start)
    let second = RangeEnd(end)
    let sharesUnit = first.isLayered && second.isLayered && first.unit == second.unit
    let sharesAffix =
      sharesUnit && first.affix == second.affix
      && first.affix.length > 1
    let pieces = PatternPieces(pattern)
    var result = Self.literal(pieces.before)
    if sharesUnit { result += Self.shared(first.unit.prefix) }
    if sharesAffix { result += Self.shared(first.affix.prefix) }
    result += first.parts(unit: !sharesUnit, affix: !sharesAffix).map {
      NumberRangePart($0, source: .startRange)
    }
    let repeats = !sharesUnit && !first.unit.isEmpty || !sharesAffix && !first.affix.isEmpty
    result += Self.literal(repeats ? Self.spaced(pieces.between) : pieces.between)
    result += second.parts(unit: !sharesUnit, affix: !sharesAffix).map {
      NumberRangePart($0, source: .endRange)
    }
    if sharesAffix { result += Self.shared(second.affix.suffix) }
    if sharesUnit { result += Self.shared(second.unit.suffix) }
    return result + Self.literal(pieces.after)
  }

  private static func shared(_ parts: [NumberFormatPart]) -> [NumberRangePart] {
    parts.map { NumberRangePart($0, source: .shared) }
  }

  /// A shared literal piece, or none for empty text.
  private static func literal(_ text: String) -> [NumberRangePart] {
    text.isEmpty ? [] : [NumberRangePart(type: .literal, value: text, source: .shared)]
  }

  /// The separator with a space at each end that has none.
  private static func spaced(_ separator: String) -> String {
    let before = separator.first?.isWhitespace == true ? "" : " "
    let after = separator.last?.isWhitespace == true ? "" : " "
    return before + separator + after
  }
}

/// The text of a range pattern around its two numbers.
private struct PatternPieces {
  var before = ""
  var between = "–"
  var after = ""

  init(_ pattern: String) {
    guard let first = pattern.range(of: "{0}"), let second = pattern.range(of: "{1}"),
      first.upperBound <= second.lowerBound
    else { return }
    before = String(pattern[..<first.lowerBound])
    between = String(pattern[first.upperBound..<second.lowerBound])
    after = String(pattern[second.upperBound...])
  }
}
