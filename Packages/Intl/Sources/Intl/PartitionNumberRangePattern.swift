/// PartitionNumberRangePattern ( numberFormat, x, y ): two numbers written
/// as a range, or one approximate number where both are written the same;
/// nil where either is not a number, where ECMA-402 throws a RangeError.
///
/// ECMA-402 section 16.5.19: <https://tc39.es/ecma402/#sec-partitionnumberrangepattern>
public func partitionNumberRangePattern(
  _ start: IntlMathematicalValue, _ end: IntlMathematicalValue, _ options: NumberFormatOptions
) -> [NumberRangePart]? {
  if start == .nan || end == .nan { return nil }
  let startParts = partitionNumberPattern(start, options)
  let endParts = partitionNumberPattern(end, options)
  if startParts.map(\.value).joined() == endParts.map(\.value).joined() {
    return formatApproximately(start, startParts, options).map {
      NumberRangePart($0, source: .shared)
    }
  }
  let pattern = RangePatternData.standard.pattern(
    locale: options.locale, numberingSystem: options.numberingSystem)
  return NumberRangeCollapse(pattern: pattern).parts(start: startParts, end: endParts)
}

/// FormatApproximately ( numberFormat, result ): a number's pieces with the
/// locale's approximately sign where its sign goes, before the sign if it
/// has one.
///
/// ECMA-402 section 16.5.20: <https://tc39.es/ecma402/#sec-formatapproximately>
func formatApproximately(
  _ value: IntlMathematicalValue, _ parts: [NumberFormatPart], _ options: NumberFormatOptions
) -> [NumberFormatPart] {
  let sign = LocaleNumberFormat.of(
    locale: options.locale, numberingSystem: options.numberingSystem
  ).symbols.approximatelySign
  if sign.isEmpty { return parts }
  var signed = options
  signed.signDisplay = .always
  let index = partitionNumberPattern(value, signed).firstIndex { $0.type.isSign } ?? 0
  var approximate = parts
  approximate.insert(NumberFormatPart(type: .approximatelySign, value: sign), at: index)
  return approximate
}

extension NumberFormatPartType {
  /// Whether the piece is a number's plus or minus sign.
  var isSign: Bool { self == .minusSign || self == .plusSign }
}
