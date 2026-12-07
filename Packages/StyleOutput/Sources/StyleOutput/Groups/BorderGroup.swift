/// The border properties. None of them inherit.
///
/// A border width's initial value is `medium`, but its computed value is 0
/// while the border's style is `none` or `hidden`, and the initial style is
/// `none`; so the widths here start at 0.
struct BorderGroup: Hashable, Sendable {
  var bottomColor = StyleColor.currentColor
  var bottomLeftRadius = CornerRadius.zero
  var bottomRightRadius = CornerRadius.zero
  var bottomStyle = LineStyle.none
  var bottomWidth = 0.0
  var leftColor = StyleColor.currentColor
  var leftStyle = LineStyle.none
  var leftWidth = 0.0
  var rightColor = StyleColor.currentColor
  var rightStyle = LineStyle.none
  var rightWidth = 0.0
  var topColor = StyleColor.currentColor
  var topLeftRadius = CornerRadius.zero
  var topRightRadius = CornerRadius.zero
  var topStyle = LineStyle.none
  var topWidth = 0.0

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    bottomColor = try container.value(of: .borderBottomColor, default: bottomColor)
    bottomLeftRadius = try container.value(of: .borderBottomLeftRadius, default: bottomLeftRadius)
    bottomRightRadius = try container.value(
      of: .borderBottomRightRadius, default: bottomRightRadius)
    bottomStyle = try container.value(of: .borderBottomStyle, default: bottomStyle)
    bottomWidth = try container.value(of: .borderBottomWidth, default: bottomWidth)
    leftColor = try container.value(of: .borderLeftColor, default: leftColor)
    leftStyle = try container.value(of: .borderLeftStyle, default: leftStyle)
    leftWidth = try container.value(of: .borderLeftWidth, default: leftWidth)
    rightColor = try container.value(of: .borderRightColor, default: rightColor)
    rightStyle = try container.value(of: .borderRightStyle, default: rightStyle)
    rightWidth = try container.value(of: .borderRightWidth, default: rightWidth)
    topColor = try container.value(of: .borderTopColor, default: topColor)
    topLeftRadius = try container.value(of: .borderTopLeftRadius, default: topLeftRadius)
    topRightRadius = try container.value(of: .borderTopRightRadius, default: topRightRadius)
    topStyle = try container.value(of: .borderTopStyle, default: topStyle)
    topWidth = try container.value(of: .borderTopWidth, default: topWidth)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(bottomColor, as: .borderBottomColor, unless: initial.bottomColor)
    try container.encode(
      bottomLeftRadius, as: .borderBottomLeftRadius, unless: initial.bottomLeftRadius)
    try container.encode(
      bottomRightRadius, as: .borderBottomRightRadius, unless: initial.bottomRightRadius)
    try container.encode(bottomStyle, as: .borderBottomStyle, unless: initial.bottomStyle)
    try container.encode(bottomWidth, as: .borderBottomWidth, unless: initial.bottomWidth)
    try container.encode(leftColor, as: .borderLeftColor, unless: initial.leftColor)
    try container.encode(leftStyle, as: .borderLeftStyle, unless: initial.leftStyle)
    try container.encode(leftWidth, as: .borderLeftWidth, unless: initial.leftWidth)
    try container.encode(rightColor, as: .borderRightColor, unless: initial.rightColor)
    try container.encode(rightStyle, as: .borderRightStyle, unless: initial.rightStyle)
    try container.encode(rightWidth, as: .borderRightWidth, unless: initial.rightWidth)
    try container.encode(topColor, as: .borderTopColor, unless: initial.topColor)
    try container.encode(topLeftRadius, as: .borderTopLeftRadius, unless: initial.topLeftRadius)
    try container.encode(
      topRightRadius, as: .borderTopRightRadius, unless: initial.topRightRadius)
    try container.encode(topStyle, as: .borderTopStyle, unless: initial.topStyle)
    try container.encode(topWidth, as: .borderTopWidth, unless: initial.topWidth)
  }
}

extension ComputedStyle {
  /// `border-bottom-color`. Initial value: `currentcolor`.
  public var borderBottomColor: StyleColor {
    get { border.value.bottomColor }
    set { border.value.bottomColor = newValue }
  }

  /// `border-bottom-style`. Initial value: `none`.
  public var borderBottomStyle: LineStyle {
    get { border.value.bottomStyle }
    set { border.value.bottomStyle = newValue }
  }

  /// `border-bottom-width` in CSS pixels; 0 when the style is `none` or
  /// `hidden`.
  public var borderBottomWidth: Double {
    get { border.value.bottomWidth }
    set { border.value.bottomWidth = newValue }
  }

  /// `border-left-color`. Initial value: `currentcolor`.
  public var borderLeftColor: StyleColor {
    get { border.value.leftColor }
    set { border.value.leftColor = newValue }
  }

  /// `border-left-style`. Initial value: `none`.
  public var borderLeftStyle: LineStyle {
    get { border.value.leftStyle }
    set { border.value.leftStyle = newValue }
  }

  /// `border-left-width` in CSS pixels; 0 when the style is `none` or
  /// `hidden`.
  public var borderLeftWidth: Double {
    get { border.value.leftWidth }
    set { border.value.leftWidth = newValue }
  }

  /// `border-right-color`. Initial value: `currentcolor`.
  public var borderRightColor: StyleColor {
    get { border.value.rightColor }
    set { border.value.rightColor = newValue }
  }

  /// `border-right-style`. Initial value: `none`.
  public var borderRightStyle: LineStyle {
    get { border.value.rightStyle }
    set { border.value.rightStyle = newValue }
  }

  /// `border-right-width` in CSS pixels; 0 when the style is `none` or
  /// `hidden`.
  public var borderRightWidth: Double {
    get { border.value.rightWidth }
    set { border.value.rightWidth = newValue }
  }

  /// `border-top-color`. Initial value: `currentcolor`.
  public var borderTopColor: StyleColor {
    get { border.value.topColor }
    set { border.value.topColor = newValue }
  }

  /// `border-top-style`. Initial value: `none`.
  public var borderTopStyle: LineStyle {
    get { border.value.topStyle }
    set { border.value.topStyle = newValue }
  }

  /// `border-top-width` in CSS pixels; 0 when the style is `none` or
  /// `hidden`.
  public var borderTopWidth: Double {
    get { border.value.topWidth }
    set { border.value.topWidth = newValue }
  }
}
