import StyleOutput

/// `color-interpolation-filters`: `auto | sRGB | linearRGB`, initially
/// `linearRGB`, inherited; the color space filter primitives work in:
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#ColorInterpolationFiltersProperty).
/// Nothing filters yet.
enum ColorInterpolationFiltersProperty {
  static let definition = PropertyDefinition.keyword(
    .colorInterpolationFilters, ValueGrammar.keywords(of: ColorInterpolationFilters.self))
}
