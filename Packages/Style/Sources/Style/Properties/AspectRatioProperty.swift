import StyleOutput

/// `aspect-ratio: auto || <ratio>` (CSS Sizing 4, section 4.1), a ratio
/// being `<number [0,∞]> [ / <number [0,∞]> ]?`, "where if the second
/// number is omitted, it defaults to 1".
enum AspectRatioProperty {
  static let definition = PropertyDefinition.longhand(.aspectRatio, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var isAuto = cursor.consumeKeyword("auto")
    guard let width = cursor.consumeNumber(range: .nonNegative) else {
      return isAuto ? .aspectRatio(.auto) : nil
    }
    var height = 1.0
    if cursor.consumeDelimiter("/") {
      guard let second = cursor.consumeNumber(range: .nonNegative) else { return nil }
      height = second
    }
    if !isAuto { isAuto = cursor.consumeKeyword("auto") }
    return .aspectRatio(
      isAuto
        ? .autoOr(width: width, height: height) : .ratio(width: width, height: height))
  }
}
