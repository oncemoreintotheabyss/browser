/// The computed value of `color-interpolation-filters`: the color space
/// filter primitives work in. Each raw value is the CSS keyword, which is
/// also the JSON form. Nothing filters yet.
///
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#ColorInterpolationFiltersProperty)
public enum ColorInterpolationFilters: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case linearRGB = "linearrgb"
  case sRGB = "srgb"
}
