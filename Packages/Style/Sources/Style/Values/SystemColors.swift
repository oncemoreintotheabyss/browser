import StyleOutput

/// The `<system-color>` keywords of CSS Color 4, section 6.2, and the
/// deprecated ones of its Appendix A, keyed by name in lowercase.
///
/// The section lets a user agent "return fixed values for the used value of
/// system colors which do not reflect customisation or theming choices made
/// by the user", and there is only a light color scheme so far, so each is
/// a fixed sRGB color: the ones Chromium and WebKit use in a light scheme
/// where they agree. A system color is resolved when it is parsed. The
/// deprecated keywords "compute to the color of" the system color the
/// appendix names.
enum SystemColors {
  static func color(named name: String) -> AbsoluteColor? {
    guard let value = values[deprecated[name] ?? name] else { return nil }
    return AbsoluteColor(rgb: value)
  }

  private static let values: [String: UInt32] = [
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
