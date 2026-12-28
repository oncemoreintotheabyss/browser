/// `zoom`: `<number [0,∞]> | <percentage [0,∞]>`, initially 1, not
/// inherited; a factor every length of the element and its descendants is
/// scaled by:
/// [CSS Viewport 1](https://drafts.csswg.org/css-viewport/#zoom-property).
/// `normal` is accepted too, as browsers and web-platform-tests'
/// `css/css-viewport/zoom/parsing` do; it computes to 1.
/// Nothing zooms yet, and `StyleOutput` does not carry it.
enum ZoomProperty {
  static let property = UncarriedProperty(name: "zoom", isInherited: false)

  /// A percentage is kept as one, for `element.style`; it computes to the
  /// number it is a hundredth of.
  static let definition = PropertyDefinition.uncarried(property) { cursor in
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    if let number = cursor.consumeNumber(range: .nonNegative) { return .number(number) }
    if case .percentage(let number) = cursor.next?.tokenKind, number.value < 0 { return nil }
    return cursor.consumePercentage().map { .length(.percent(max($0, 0))) }
  }
}
