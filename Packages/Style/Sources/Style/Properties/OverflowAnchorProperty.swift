/// `overflow-anchor`: `auto | none`, initially `auto`, not inherited;
/// whether a box may be a scroll anchor:
/// [CSS Scroll Anchoring 1](https://drafts.csswg.org/css-scroll-anchoring-1/#propdef-overflow-anchor).
/// Nothing anchors scrolling yet, and `StyleOutput` does not carry it.
enum OverflowAnchorProperty {
  static let property = UncarriedProperty(name: "overflow-anchor", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["auto", "none"])
  }
}
