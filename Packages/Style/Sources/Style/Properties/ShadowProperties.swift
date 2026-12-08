import StyleOutput

/// `box-shadow` and `text-shadow`: CSS Backgrounds 3, section 6.1, and CSS
/// Text Decoration 3, section 4.
enum ShadowProperties {
  static let boxShadow = PropertyDefinition.longhand(.boxShadow) { list(&$0, isBox: true) }
  static let textShadow = PropertyDefinition.longhand(.textShadow) { list(&$0, isBox: false) }

  /// `none | <shadow>#`.
  private static func list(_ cursor: inout ValueCursor, isBox: Bool) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .shadows([]) }
    var shadows: [SpecifiedShadow] = []
    repeat {
      guard let shadow = shadow(&cursor, isBox: isBox) else { return nil }
      shadows.append(shadow)
    } while cursor.consumeComma()
    return .shadows(shadows)
  }

  /// For boxes, `<color>? && [ <length>{2} <length [0,∞]>? <length>? ] &&
  /// inset?`; for text, `<color>? && <length>{2} <length [0,∞]>?`.
  private static func shadow(_ cursor: inout ValueCursor, isBox: Bool) -> SpecifiedShadow? {
    var color: StyleColor?
    var lengths: [SpecifiedLength]?
    var isInset = false
    while let next = cursor.next, next.tokenKind != .comma {
      if isBox, !isInset, cursor.consumeKeyword("inset") {
        isInset = true
      } else if color == nil, let value = cursor.consumeColor() {
        color = value
      } else if lengths == nil, let values = shadowLengths(&cursor, maximum: isBox ? 4 : 3) {
        lengths = values
      } else {
        return nil
      }
    }
    guard let lengths else { return nil }
    return SpecifiedShadow(
      offsetX: lengths[0], offsetY: lengths[1],
      blur: lengths.count > 2 ? lengths[2] : nil,
      spread: lengths.count > 3 ? lengths[3] : nil,
      color: color, isInset: isInset)
  }

  /// Two to `maximum` lengths in a row; the third, the blur, may not be
  /// negative.
  private static func shadowLengths(_ cursor: inout ValueCursor, maximum: Int) -> [SpecifiedLength]?
  {
    var values: [SpecifiedLength] = []
    while values.count < maximum {
      let range: ValueCursor.NumericRange = values.count == 2 ? .nonNegative : .all
      guard let length = cursor.consumeLength(allowsPercentage: false, range: range) else { break }
      values.append(length)
    }
    return values.count >= 2 ? values : nil
  }
}

/// A shadow as written, before its lengths are computed.
public struct SpecifiedShadow: Sendable, Hashable {
  public var offsetX: SpecifiedLength
  public var offsetY: SpecifiedLength
  public var blur: SpecifiedLength?
  public var spread: SpecifiedLength?
  public var color: StyleColor?
  public var isInset: Bool
}
