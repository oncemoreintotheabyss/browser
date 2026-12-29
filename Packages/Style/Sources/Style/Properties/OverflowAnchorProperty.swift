import StyleOutput

/// `overflow-anchor`: `auto | none`, initially `auto`, not inherited;
/// whether a box may be a scroll anchor:
/// [CSS Scroll Anchoring 1](https://drafts.csswg.org/css-scroll-anchoring-1/#propdef-overflow-anchor).
/// Nothing anchors scrolling yet.
enum OverflowAnchorProperty {
  static let definition = PropertyDefinition.keyword(
    .overflowAnchor, ValueGrammar.keywords(of: OverflowAnchor.self))
}
