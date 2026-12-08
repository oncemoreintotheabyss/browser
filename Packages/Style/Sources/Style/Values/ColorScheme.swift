/// A color scheme this browser can render in: CSS Color Adjust 1,
/// section 2. The user's preference is `MediaEnvironment`'s
/// `preferredColorScheme`; an element's used one decides `light-dark()`
/// and the system colors.
public enum ColorScheme: String, Sendable, Hashable, CaseIterable {
  case light
  case dark
}

/// A computed `color-scheme`: the schemes an element supports, in order,
/// and whether `only` was given. `normal` is no schemes.
///
/// https://drafts.csswg.org/css-color-adjust-1/#color-scheme-prop
public struct ColorSchemeValue: Sendable, Hashable {
  /// The schemes named, `light` and `dark` in lowercase and any other
  /// `<custom-ident>` as written.
  public var schemes: [String]
  public var isOnly: Bool

  public init(schemes: [String] = [], isOnly: Bool = false) {
    self.schemes = schemes
    self.isOnly = isOnly
  }

  public static let normal = Self()

  /// The scheme to use for a user who prefers `preferred`: that one if it
  /// is supported, else the first supported one this browser has; nil
  /// when none is (CSS Color Adjust 1, section 2.1: "If the user's
  /// preferred color scheme ... is one of the supported color schemes,
  /// use that ... Otherwise, if the user agent supports at least one of
  /// the supported color schemes, use one of those").
  public func used(preferring preferred: ColorScheme) -> ColorScheme? {
    let known = schemes.compactMap(ColorScheme.init(rawValue:))
    return known.contains(preferred) ? preferred : known.first
  }
}
