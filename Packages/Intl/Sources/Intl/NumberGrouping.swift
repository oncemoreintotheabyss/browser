/// When a number's integer digits are split into groups, as Intl.NumberFormat's
/// `useGrouping` option says.
///
/// ECMA-402 section 16.1.1, the `useGrouping` option: <https://tc39.es/ecma402/#sec-intl.numberformat>
public enum NumberGrouping: Hashable, Sendable {
  /// Whenever the integer has more digits than the first group: `"always"`.
  case always
  /// When at least the locale's minimum grouping digits come before the
  /// first separator: `"auto"`.
  case auto
  /// When at least two digits come before the first separator: `"min2"`.
  case min2
  /// Never: `false`.
  case never
}

extension NumberPattern {
  /// A number's integer digits split into groups by the pattern's grouping
  /// sizes, most significant first: one group when the pattern or the
  /// grouping does not group, or the integer is too short.
  public func groups(of integer: String, grouping: NumberGrouping, minimumGroupingDigits: Int)
    -> [String]
  {
    let minimum =
      switch grouping {
      case .always: 1
      case .auto: minimumGroupingDigits
      case .min2: 2
      case .never: Int.max
      }
    let digits = Array(integer)
    guard primaryGroupingSize > 0, minimum != Int.max,
      digits.count >= primaryGroupingSize + minimum
    else { return [integer] }
    var groups = [String(digits.suffix(primaryGroupingSize))]
    var end = digits.count - primaryGroupingSize
    let size = max(secondaryGroupingSize, 1)
    while end > 0 {
      let start = max(end - size, 0)
      groups.insert(String(digits[start..<end]), at: 0)
      end = start
    }
    return groups
  }
}
