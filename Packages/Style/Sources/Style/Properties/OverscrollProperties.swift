import StyleOutput

/// `overscroll-behavior`, its longhands, and `overscroll-container-type`,
/// what a scroll container does when scrolled past its edge:
/// [CSS Overscroll Behavior 2](https://drafts.csswg.org/css-overscroll-2/).
/// None inherit. Nothing scrolls past an edge yet.
enum OverscrollProperties {
  /// `contain | none | auto | chain`, initially `auto`.
  static let overscrollBehaviorX = PropertyDefinition.keyword(.overscrollBehaviorX, behaviors)
  static let overscrollBehaviorY = PropertyDefinition.keyword(.overscrollBehaviorY, behaviors)
  static let overscrollBehaviorInline = PropertyDefinition.logical(.overscrollBehaviorInline) {
    cursor in
    ValueGrammar.keyword(&cursor, behaviors)
  }
  static let overscrollBehaviorBlock = PropertyDefinition.logical(.overscrollBehaviorBlock) {
    cursor in
    ValueGrammar.keyword(&cursor, behaviors)
  }

  /// `[ contain | none | auto | chain ]{1,2}`: `overscroll-behavior-x`,
  /// then `overscroll-behavior-y`, which is the same as `x` when left out.
  static let overscrollBehavior = PropertyDefinition(
    longhands: [.physical(.overscrollBehaviorX), .physical(.overscrollBehaviorY)]
  ) { cursor in
    guard let horizontal = ValueGrammar.keyword(&cursor, behaviors) else { return nil }
    let vertical = ValueGrammar.keyword(&cursor, behaviors) ?? horizontal
    return [.specified(horizontal), .specified(vertical)]
  }

  /// `auto | push | overlay | none`, initially `auto`.
  static let overscrollContainerType = PropertyDefinition.keyword(
    .overscrollContainerType, ValueGrammar.keywords(of: OverscrollContainerType.self))

  private static let behaviors = ValueGrammar.keywords(of: OverscrollBehavior.self)
}
