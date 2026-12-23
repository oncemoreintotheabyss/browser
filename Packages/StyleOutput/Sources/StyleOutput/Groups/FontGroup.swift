/// The font properties. All of them inherit.
struct FontGroup: Hashable, Sendable {
  var family = [FontFamily.generic(.serif)]
  var featureSettings: [FontFeatureSetting] = []
  var size = 16.0
  var stretch = 100.0
  var style = FontStyle.normal
  var weight = 400.0

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    family = try container.value(of: .fontFamily, default: family)
    featureSettings = try container.value(of: .fontFeatureSettings, default: featureSettings)
    size = try container.value(of: .fontSize, default: size)
    stretch = try container.value(of: .fontStretch, default: stretch)
    style = try container.value(of: .fontStyle, default: style)
    weight = try container.value(of: .fontWeight, default: weight)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(family, as: .fontFamily, unless: initial.family)
    try container.encode(
      featureSettings, as: .fontFeatureSettings, unless: initial.featureSettings)
    try container.encode(size, as: .fontSize, unless: initial.size)
    try container.encode(stretch, as: .fontStretch, unless: initial.stretch)
    try container.encode(style, as: .fontStyle, unless: initial.style)
    try container.encode(weight, as: .fontWeight, unless: initial.weight)
  }
}

extension ComputedStyle {
  /// `font-family`, in order of preference. CSS leaves the initial value to
  /// the browser; here it is the generic `serif`.
  public var fontFamily: [FontFamily] {
    get { font.value.family }
    set { font.value.family = newValue }
  }

  /// `font-feature-settings`, in the order written, empty for `normal`.
  /// Initial value: `normal`. Typesetting does not apply them yet.
  public var fontFeatureSettings: [FontFeatureSetting] {
    get { font.value.featureSettings }
    set { font.value.featureSettings = newValue }
  }

  /// `font-size` in CSS pixels. Initial value: `medium`, which is 16.
  public var fontSize: Double {
    get { font.value.size }
    set { font.value.size = newValue }
  }

  /// `font-stretch` as a percentage, where 100 is `normal`, 75 is
  /// `condensed`, and 125 is `expanded`. Initial value: 100.
  public var fontStretch: Double {
    get { font.value.stretch }
    set { font.value.stretch = newValue }
  }

  /// `font-style`. Initial value: `normal`.
  public var fontStyle: FontStyle {
    get { font.value.style }
    set { font.value.style = newValue }
  }

  /// `font-weight` as a number from 1 to 1000, where 400 is `normal` and 700
  /// is `bold`. `bolder` and `lighter` are already resolved. Initial value:
  /// 400.
  public var fontWeight: Double {
    get { font.value.weight }
    set { font.value.weight = newValue }
  }
}
