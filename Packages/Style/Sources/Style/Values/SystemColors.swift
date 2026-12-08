import StyleOutput

/// The `<system-color>` keywords of CSS Color 4, section 6.2, and the
/// deprecated ones of its Appendix A, keyed by name in lowercase.
///
/// The section lets a user agent "return fixed values for the used value of
/// system colors which do not reflect customisation or theming choices made
/// by the user", so each is a fixed sRGB color per color scheme: in a light
/// scheme the ones Chromium and WebKit use where they agree, in a dark one
/// Chromium's. A system color is resolved for the element's used color
/// scheme, when its declaration is computed. The deprecated keywords
/// "compute to the color of" the system color the appendix names.
enum SystemColors {
  static func color(named name: String, in scheme: ColorScheme) -> AbsoluteColor? {
    let key = deprecated[name] ?? name
    let table = scheme == .dark ? darkValues : lightValues
    guard let value = table[key] ?? lightValues[key] else { return nil }
    return AbsoluteColor(rgb: value)
  }

  /// The differences from the light scheme in a dark one; the rest (`Mark`,
  /// `MarkText`, `GrayText`) are the same in both.
  private static let darkValues: [String: UInt32] = [
    "accentcolor": 0x99c8ff,
    "accentcolortext": 0x000000,
    "activetext": 0xff9e9e,
    "buttonborder": 0x6b6b6b,
    "buttonface": 0x6b6b6b,
    "buttontext": 0xffffff,
    "canvas": 0x121212,
    "canvastext": 0xffffff,
    "field": 0x3b3b3b,
    "fieldtext": 0xffffff,
    "highlight": 0x99c8ff,
    "highlighttext": 0x000000,
    "linktext": 0x9e9eff,
    "selecteditem": 0x99c8ff,
    "selecteditemtext": 0x000000,
    "visitedtext": 0xd0adf0,
  ]

  private static let lightValues: [String: UInt32] = [
    "accentcolor": 0x0075ff,
    "accentcolortext": 0xffffff,
    "activetext": 0xff0000,
    "buttonborder": 0x767676,
    "buttonface": 0xefefef,
    "buttontext": 0x000000,
    "canvas": 0xffffff,
    "canvastext": 0x000000,
    "field": 0xffffff,
    "fieldtext": 0x000000,
    "graytext": 0x808080,
    "highlight": 0xb5d5ff,
    "highlighttext": 0x000000,
    "linktext": 0x0000ee,
    "mark": 0xffff00,
    "marktext": 0x000000,
    "selecteditem": 0x0075ff,
    "selecteditemtext": 0xffffff,
    "visitedtext": 0x551a8b,
  ]

  /// Appendix A: each deprecated keyword and the system color it computes
  /// to.
  private static let deprecated: [String: String] = [
    "activeborder": "buttonborder",
    "activecaption": "canvas",
    "appworkspace": "canvas",
    "background": "canvas",
    "buttonhighlight": "buttonface",
    "buttonshadow": "buttonface",
    "captiontext": "canvastext",
    "inactiveborder": "buttonborder",
    "inactivecaption": "canvas",
    "inactivecaptiontext": "graytext",
    "infobackground": "canvas",
    "infotext": "canvastext",
    "menu": "canvas",
    "menutext": "canvastext",
    "scrollbar": "canvas",
    "threeddarkshadow": "buttonborder",
    "threedface": "buttonface",
    "threedhighlight": "buttonborder",
    "threedlightshadow": "buttonborder",
    "threedshadow": "buttonborder",
    "window": "canvas",
    "windowframe": "buttonborder",
    "windowtext": "canvastext",
  ]
}

extension AbsoluteColor {
  /// An opaque color from 0xRRGGBB.
  init(rgb value: UInt32) {
    self.init(
      red: Double((value >> 16) & 0xff) / 255,
      green: Double((value >> 8) & 0xff) / 255,
      blue: Double(value & 0xff) / 255,
      alpha: 1
    )
  }
}
