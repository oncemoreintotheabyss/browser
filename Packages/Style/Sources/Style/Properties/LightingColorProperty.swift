import StyleOutput

/// `lighting-color`: `<color>`, initially `white`, not inherited; the
/// light of `feDiffuseLighting` and `feSpecularLighting`:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#LightingColorProperty).
/// Nothing filters yet.
enum LightingColorProperty {
  static let definition = PropertyDefinition.longhand(.lightingColor, ValueGrammar.color)
}
