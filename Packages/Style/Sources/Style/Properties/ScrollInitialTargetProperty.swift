/// `scroll-initial-target`: `none | nearest`, initially `none`, not
/// inherited; whether a box sets its scroll container's initial scroll
/// position:
/// [CSS Scroll Snap 2](https://drafts.csswg.org/css-scroll-snap-2/#propdef-scroll-initial-target).
/// Nothing scrolls to it yet, and `StyleOutput` does not carry it.
enum ScrollInitialTargetProperty {
  static let property = UncarriedProperty(name: "scroll-initial-target", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["nearest", "none"])
  }
}
