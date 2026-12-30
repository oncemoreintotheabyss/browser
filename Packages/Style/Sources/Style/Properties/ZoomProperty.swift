import StyleOutput

/// `zoom`: `<number [0,∞]> | <percentage [0,∞]>`, initially 1, not
/// inherited; a factor every length of the element and its descendants is
/// scaled by:
/// [CSS Viewport 1](https://drafts.csswg.org/css-viewport/#zoom-property).
/// `normal` is accepted too, as browsers and web-platform-tests'
/// `css/css-viewport/zoom/parsing` do; it computes to 1.
/// Layout and Paint do the scaling, as computed values are not scaled.
enum ZoomProperty {
  /// A percentage is kept as one, for `element.style`; it computes to the
  /// number it is a hundredth of.
  static let definition = PropertyDefinition.longhand(.zoom) { cursor in
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    if let number = cursor.consumeNumber(range: .nonNegative) { return .number(number) }
    if case .percentage(let number) = cursor.next?.tokenKind, number.value < 0 { return nil }
    return cursor.consumePercentage().map { .length(.percent(max($0, 0))) }
  }
}
