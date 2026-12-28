/// `lighting-color`: `<color>`, initially `white`, not inherited; the
/// light of `feDiffuseLighting` and `feSpecularLighting`:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#LightingColorProperty).
/// Nothing filters yet, and `StyleOutput` does not carry it.
enum LightingColorProperty {
  static let property = UncarriedProperty(name: "lighting-color", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property, ValueGrammar.color)
}
