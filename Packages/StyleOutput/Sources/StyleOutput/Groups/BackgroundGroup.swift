/// The background properties. None of them inherit. Background images and
/// their layers will join `background-color` here.
struct BackgroundGroup: Hashable, Sendable {
  var color = StyleColor.transparent

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    color = try container.value(of: .backgroundColor, default: color)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(color, as: .backgroundColor, unless: initial.color)
  }
}

extension ComputedStyle {
  /// `background-color`. Initial value: `transparent`.
  public var backgroundColor: StyleColor {
    get { background.value.color }
    set { background.value.color = newValue }
  }
}
