import StyleOutput

/// `scroll-initial-target`: `none | nearest`, initially `none`, not
/// inherited; whether a box sets its scroll container's initial scroll
/// position:
/// [CSS Scroll Snap 2](https://drafts.csswg.org/css-scroll-snap-2/#propdef-scroll-initial-target).
/// Nothing scrolls to it yet.
enum ScrollInitialTargetProperty {
  static let definition = PropertyDefinition.keyword(
    .scrollInitialTarget, ValueGrammar.keywords(of: ScrollInitialTarget.self))
}
