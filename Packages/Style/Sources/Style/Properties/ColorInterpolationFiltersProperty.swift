/// `color-interpolation-filters`: `auto | sRGB | linearRGB`, initially
/// `linearRGB`, inherited; the color space filter primitives work in:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#ColorInterpolationFiltersProperty).
/// Nothing filters yet, and `StyleOutput` does not carry it.
enum ColorInterpolationFiltersProperty {
  static let property = UncarriedProperty(
    name: "color-interpolation-filters", isInherited: true)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["auto", "linearrgb", "srgb"])
  }
}
