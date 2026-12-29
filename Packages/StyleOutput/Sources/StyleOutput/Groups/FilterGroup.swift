/// The colors and opacity filter primitives take from the element that
/// holds them: `feFlood`, `feDropShadow`, and the lighting primitives.
/// None of them inherit. Nothing filters yet.
///
/// [Filter Effects 1](https://drafts.fxtf.org/filter-effects-1/#FloodColorProperty)
struct FilterGroup: Hashable, Sendable {
  var floodColor = StyleColor.absolute(.black)
  var floodOpacity = 1.0
  var lightingColor = StyleColor.absolute(.white)

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    floodColor = try container.value(of: .floodColor, default: floodColor)
    floodOpacity = try container.value(of: .floodOpacity, default: floodOpacity)
    lightingColor = try container.value(of: .lightingColor, default: lightingColor)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(floodColor, as: .floodColor, unless: initial.floodColor)
    try container.encode(floodOpacity, as: .floodOpacity, unless: initial.floodOpacity)
    try container.encode(lightingColor, as: .lightingColor, unless: initial.lightingColor)
  }
}

extension ComputedStyle {
  /// `flood-color`, the color of `feFlood` and `feDropShadow`. Initial
  /// value: `black`.
  public var floodColor: StyleColor {
    get { filter.value.floodColor }
    set { filter.value.floodColor = newValue }
  }

  /// `flood-opacity`, from 0 to 1, the opacity of `feFlood` and
  /// `feDropShadow`. Initial value: 1.
  public var floodOpacity: Double {
    get { filter.value.floodOpacity }
    set { filter.value.floodOpacity = newValue }
  }

  /// `lighting-color`, the light of `feDiffuseLighting` and
  /// `feSpecularLighting`. Initial value: `white`.
  public var lightingColor: StyleColor {
    get { filter.value.lightingColor }
    set { filter.value.lightingColor = newValue }
  }
}
