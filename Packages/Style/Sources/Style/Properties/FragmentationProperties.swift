import StyleOutput

/// `orphans` and `widows`, of CSS Fragmentation 3 (section 3.3): an
/// `<integer [1,∞]>`. Nothing fragments yet; they are computed for
/// `getComputedStyle()`.
enum FragmentationProperties {
  static let orphans = PropertyDefinition.longhand(.orphans, positiveInteger)

  static let widows = PropertyDefinition.longhand(.widows, positiveInteger)

  /// `<integer [1,∞]>`: a written integer below 1 is invalid, and a math
  /// function's is clamped to 1 (CSS Values 4, section 10.12).
  static func positiveInteger(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let integer = cursor.consumeInteger() else { return nil }
    if integer >= 1 { return .integer(integer) }
    return isLiteral ? nil : .integer(1)
  }
}
