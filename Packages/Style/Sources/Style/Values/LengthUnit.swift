/// A unit of `<length>`, as CSS Values 4, section 6, defines them.
///
/// The raw value is the unit as CSS writes it, in lowercase; units are
/// ASCII case-insensitive (`1Q` is `1q`).
public enum LengthUnit: String, Sendable, Hashable, CaseIterable {
  // Absolute lengths, section 6.2.
  case centimeters = "cm"
  case inches = "in"
  case millimeters = "mm"
  case picas = "pc"
  case pixels = "px"
  case points = "pt"
  case quarterMillimeters = "q"

  // Font-relative lengths, section 6.1.1.
  case capHeight = "cap"
  case characterAdvance = "ch"
  /// `em`: the computed font size.
  case fontSize = "em"
  case ideographAdvance = "ic"
  case lineHeight = "lh"
  case rootCapHeight = "rcap"
  case rootCharacterAdvance = "rch"
  /// `rem`: the root element's computed font size.
  case rootFontSize = "rem"
  case rootIdeographAdvance = "ric"
  case rootLineHeight = "rlh"
  case rootXHeight = "rex"
  case xHeight = "ex"

  // Viewport-percentage lengths, section 6.1.2. There is one viewport
  // size here, so the small, large, and dynamic variants are equal.
  case viewportBlock = "vb"
  case viewportHeight = "vh"
  case viewportInline = "vi"
  case viewportMaximum = "vmax"
  case viewportMinimum = "vmin"
  case viewportWidth = "vw"
  case dynamicViewportBlock = "dvb"
  case dynamicViewportHeight = "dvh"
  case dynamicViewportInline = "dvi"
  case dynamicViewportMaximum = "dvmax"
  case dynamicViewportMinimum = "dvmin"
  case dynamicViewportWidth = "dvw"
  case largeViewportBlock = "lvb"
  case largeViewportHeight = "lvh"
  case largeViewportInline = "lvi"
  case largeViewportMaximum = "lvmax"
  case largeViewportMinimum = "lvmin"
  case largeViewportWidth = "lvw"
  case smallViewportBlock = "svb"
  case smallViewportHeight = "svh"
  case smallViewportInline = "svi"
  case smallViewportMaximum = "svmax"
  case smallViewportMinimum = "svmin"
  case smallViewportWidth = "svw"

  // Container query lengths, CSS Conditional 5, section 9.1. No element
  // is a query container here (there is no `container-type`), so each
  // falls back to the small viewport size in its axis.
  case containerBlock = "cqb"
  case containerHeight = "cqh"
  case containerInline = "cqi"
  case containerMaximum = "cqmax"
  case containerMinimum = "cqmin"
  case containerWidth = "cqw"

  /// The unit a dimension token's unit names, matched without regard to
  /// ASCII case.
  public init?(unit: String) {
    self.init(rawValue: unit.lowercased())
  }

  /// CSS pixels per unit for an absolute unit, from the table of section
  /// 6.2: 1in = 2.54cm = 96px, 1pt = 1/72in, 1pc = 1/6in, 1Q = 1/40cm.
  /// Nil for a relative unit.
  public var pixelsPerUnit: Double? {
    switch self {
    case .centimeters: 96 / 2.54
    case .inches: 96
    case .millimeters: 96 / 25.4
    case .picas: 16
    case .pixels: 1
    case .points: 96.0 / 72
    case .quarterMillimeters: 96 / 101.6
    default: nil
    }
  }
}
