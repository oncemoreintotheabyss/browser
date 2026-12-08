/// The text decoration properties. None of them inherit: decorations
/// propagate to the text inside a box by CSS Text Decoration's own rules,
/// which Paint applies.
struct DecorationGroup: Hashable, Sendable {
  var color = StyleColor.currentColor
  var line = TextDecorationLine.none
  var style = TextDecorationStyle.solid
  var thickness = TextDecorationThickness.auto
  var underlineOffset = TextUnderlineOffset.auto

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    color = try container.value(of: .textDecorationColor, default: color)
    line = try container.value(of: .textDecorationLine, default: line)
    style = try container.value(of: .textDecorationStyle, default: style)
    thickness = try container.value(of: .textDecorationThickness, default: thickness)
    underlineOffset = try container.value(of: .textUnderlineOffset, default: underlineOffset)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(color, as: .textDecorationColor, unless: initial.color)
    try container.encode(line, as: .textDecorationLine, unless: initial.line)
    try container.encode(style, as: .textDecorationStyle, unless: initial.style)
    try container.encode(thickness, as: .textDecorationThickness, unless: initial.thickness)
    try container.encode(
      underlineOffset, as: .textUnderlineOffset, unless: initial.underlineOffset)
  }
}

extension ComputedStyle {
  /// `text-decoration-color`. Initial value: `currentcolor`.
  public var textDecorationColor: StyleColor {
    get { decoration.value.color }
    set { decoration.value.color = newValue }
  }

  /// `text-decoration-line`. Initial value: `none`.
  public var textDecorationLine: TextDecorationLine {
    get { decoration.value.line }
    set { decoration.value.line = newValue }
  }

  /// `text-decoration-style`. Initial value: `solid`.
  public var textDecorationStyle: TextDecorationStyle {
    get { decoration.value.style }
    set { decoration.value.style = newValue }
  }

  /// `text-decoration-thickness`. Initial value: `auto`.
  public var textDecorationThickness: TextDecorationThickness {
    get { decoration.value.thickness }
    set { decoration.value.thickness = newValue }
  }

  /// `text-underline-offset`. Initial value: `auto`.
  public var textUnderlineOffset: TextUnderlineOffset {
    get { decoration.value.underlineOffset }
    set { decoration.value.underlineOffset = newValue }
  }
}
