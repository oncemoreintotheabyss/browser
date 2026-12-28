/// `overscroll-behavior`, its longhands, and `overscroll-container-type`,
/// what a scroll container does when scrolled past its edge:
/// [CSS Overscroll Behavior 2](https://drafts.csswg.org/css-overscroll-2/).
/// None inherit. Nothing scrolls past an edge yet, and `StyleOutput` does
/// not carry them.
enum OverscrollProperties {
  static let xProperty = UncarriedProperty(name: "overscroll-behavior-x", isInherited: false)
  static let yProperty = UncarriedProperty(name: "overscroll-behavior-y", isInherited: false)
  static let inlineProperty = UncarriedProperty(
    name: "overscroll-behavior-inline", isInherited: false)
  static let blockProperty = UncarriedProperty(
    name: "overscroll-behavior-block", isInherited: false)
  static let containerTypeProperty = UncarriedProperty(
    name: "overscroll-container-type", isInherited: false)

  /// `contain | none | auto | chain`, initially `auto`.
  static let overscrollBehaviorX = PropertyDefinition.uncarried(xProperty, behavior)
  static let overscrollBehaviorY = PropertyDefinition.uncarried(yProperty, behavior)
  static let overscrollBehaviorInline = PropertyDefinition.uncarried(inlineProperty, behavior)
  static let overscrollBehaviorBlock = PropertyDefinition.uncarried(blockProperty, behavior)

  /// `[ contain | none | auto | chain ]{1,2}`: `overscroll-behavior-x`,
  /// then `overscroll-behavior-y`, which is the same as `x` when left out.
  static let overscrollBehavior = PropertyDefinition(
    longhands: [.uncarried(xProperty), .uncarried(yProperty)]
  ) { cursor in
    guard let horizontal = behavior(&cursor) else { return nil }
    let vertical = behavior(&cursor) ?? horizontal
    return [.specified(horizontal), .specified(vertical)]
  }

  /// `auto | push | overlay | none`, initially `auto`.
  static let overscrollContainerType = PropertyDefinition.uncarried(containerTypeProperty) {
    cursor in
    ValueGrammar.keyword(&cursor, ["auto", "none", "overlay", "push"])
  }

  private static func behavior(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["auto", "chain", "contain", "none"])
  }
}
