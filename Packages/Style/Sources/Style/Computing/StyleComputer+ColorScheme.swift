extension StyleComputer {
  /// The used color scheme of an element whose computed `color-scheme` is
  /// `own`: CSS Color Adjust 1, section 2.1. `normal` supports the page's
  /// supported color schemes; a value naming none this browser has, or a
  /// page that names none, is light, the user agent's own scheme.
  func usedColorScheme(of own: ColorSchemeValue) -> ColorScheme {
    let supported = own.schemes.isEmpty ? pageColorSchemes : own
    return supported.used(preferring: environment.preferredColorScheme) ?? .light
  }
}
