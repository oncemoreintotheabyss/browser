import StyleOutput

/// `contain`: [CSS Containment 2, section 2](https://drafts.csswg.org/css-contain-2/#contain-property),
/// with `inline-size` from CSS Containment 3.
enum ContainProperty {
  static let definition = PropertyDefinition.longhand(.contain, parse)

  /// `content-visibility`: `visible | auto | hidden`, [CSS Containment 2,
  /// section 4](https://drafts.csswg.org/css-contain-2/#content-visibility).
  /// Nothing skips an element's contents yet; it is computed for
  /// `getComputedStyle()`.
  static let contentVisibility = PropertyDefinition.keyword(
    .contentVisibility, ValueGrammar.keywords(of: ContentVisibility.self))

  /// `none | strict | content | [ [size | inline-size] || layout || style
  /// || paint ]`.
  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .keyword("none") }
    if cursor.consumeKeyword("strict") { return .contain(.strict) }
    if cursor.consumeKeyword("content") { return .contain(.content) }
    var containment = Containment()
    while let keyword = cursor.nextKeyword {
      switch keyword {
      case "inline-size" where !containment.inlineSize && !containment.size:
        containment.inlineSize = true
      case "layout" where !containment.layout: containment.layout = true
      case "paint" where !containment.paint: containment.paint = true
      case "size" where !containment.size && !containment.inlineSize: containment.size = true
      case "style" where !containment.style: containment.style = true
      default: return containment.isNone ? nil : .contain(containment)
      }
      _ = cursor.consume()
    }
    return containment.isNone ? nil : .contain(containment)
  }
}
