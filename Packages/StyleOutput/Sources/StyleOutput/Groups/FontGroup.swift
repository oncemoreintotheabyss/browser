/// The font properties. All of them inherit.
struct FontGroup: Hashable, Sendable {
  var family = [FontFamily.generic(.serif)]
  var featureSettings: [FontFeatureSetting] = []
  var mathDepth = 0
  var mathShift = MathShift.normal
  var mathStyle = MathStyle.normal
  var size = 16.0
  var stretch = 100.0
  var style = FontStyle.normal
  var variantCaps = FontVariantCaps.normal
  var variantEastAsian = FontVariantEastAsian.normal
  var variantEmoji = FontVariantEmoji.normal
  var variantLigatures = FontVariantLigatures.normal
  var variantNumeric = FontVariantNumeric.normal
  var variantPosition = FontVariantPosition.normal
  var weight = 400.0

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    family = try container.value(of: .fontFamily, default: family)
    featureSettings = try container.value(of: .fontFeatureSettings, default: featureSettings)
    mathDepth = try container.value(of: .mathDepth, default: mathDepth)
    mathShift = try container.value(of: .mathShift, default: mathShift)
    mathStyle = try container.value(of: .mathStyle, default: mathStyle)
    size = try container.value(of: .fontSize, default: size)
    stretch = try container.value(of: .fontStretch, default: stretch)
    style = try container.value(of: .fontStyle, default: style)
    variantCaps = try container.value(of: .fontVariantCaps, default: variantCaps)
    variantEastAsian = try container.value(of: .fontVariantEastAsian, default: variantEastAsian)
    variantEmoji = try container.value(of: .fontVariantEmoji, default: variantEmoji)
    variantLigatures = try container.value(of: .fontVariantLigatures, default: variantLigatures)
    variantNumeric = try container.value(of: .fontVariantNumeric, default: variantNumeric)
    variantPosition = try container.value(of: .fontVariantPosition, default: variantPosition)
    weight = try container.value(of: .fontWeight, default: weight)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(family, as: .fontFamily, unless: initial.family)
    try container.encode(
      featureSettings, as: .fontFeatureSettings, unless: initial.featureSettings)
    try container.encode(mathDepth, as: .mathDepth, unless: initial.mathDepth)
    try container.encode(mathShift, as: .mathShift, unless: initial.mathShift)
    try container.encode(mathStyle, as: .mathStyle, unless: initial.mathStyle)
    try container.encode(size, as: .fontSize, unless: initial.size)
    try container.encode(stretch, as: .fontStretch, unless: initial.stretch)
    try container.encode(style, as: .fontStyle, unless: initial.style)
    try container.encode(variantCaps, as: .fontVariantCaps, unless: initial.variantCaps)
    try container.encode(
      variantEastAsian, as: .fontVariantEastAsian, unless: initial.variantEastAsian)
    try container.encode(variantEmoji, as: .fontVariantEmoji, unless: initial.variantEmoji)
    try container.encode(
      variantLigatures, as: .fontVariantLigatures, unless: initial.variantLigatures)
    try container.encode(variantNumeric, as: .fontVariantNumeric, unless: initial.variantNumeric)
    try container.encode(
      variantPosition, as: .fontVariantPosition, unless: initial.variantPosition)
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

  /// `math-depth`, the nesting depth that `font-size: math` scales by
  /// (MathML Core). Initial value: 0. Inherited.
  public var mathDepth: Int {
    get { font.value.mathDepth }
    set { font.value.mathDepth = newValue }
  }

  /// `math-shift`, how high superscripts are shifted (MathML Core).
  /// Initial value: `normal`. Inherited.
  public var mathShift: MathShift {
    get { font.value.mathShift }
    set { font.value.mathShift = newValue }
  }

  /// `math-style`, whether math keeps its logical height small (MathML
  /// Core). Initial value: `normal`. Inherited.
  public var mathStyle: MathStyle {
    get { font.value.mathStyle }
    set { font.value.mathStyle = newValue }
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

  /// `font-variant-caps`. Initial value: `normal`.
  public var fontVariantCaps: FontVariantCaps {
    get { font.value.variantCaps }
    set { font.value.variantCaps = newValue }
  }

  /// `font-variant-east-asian`. Initial value: `normal`.
  public var fontVariantEastAsian: FontVariantEastAsian {
    get { font.value.variantEastAsian }
    set { font.value.variantEastAsian = newValue }
  }

  /// `font-variant-emoji`. Initial value: `normal`.
  public var fontVariantEmoji: FontVariantEmoji {
    get { font.value.variantEmoji }
    set { font.value.variantEmoji = newValue }
  }

  /// `font-variant-ligatures`. Initial value: `normal`.
  public var fontVariantLigatures: FontVariantLigatures {
    get { font.value.variantLigatures }
    set { font.value.variantLigatures = newValue }
  }

  /// `font-variant-numeric`. Initial value: `normal`.
  public var fontVariantNumeric: FontVariantNumeric {
    get { font.value.variantNumeric }
    set { font.value.variantNumeric = newValue }
  }

  /// `font-variant-position`. Initial value: `normal`.
  public var fontVariantPosition: FontVariantPosition {
    get { font.value.variantPosition }
    set { font.value.variantPosition = newValue }
  }

  /// `font-weight` as a number from 1 to 1000, where 400 is `normal` and 700
  /// is `bold`. `bolder` and `lighter` are already resolved. Initial value:
  /// 400.
  public var fontWeight: Double {
    get { font.value.weight }
    set { font.value.weight = newValue }
  }
}
