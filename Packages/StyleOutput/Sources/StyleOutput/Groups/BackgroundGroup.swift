/// The background properties. None of them inherit.
///
/// Every property but `background-color` is a list, one value per layer,
/// the first layer on top
/// ([CSS Backgrounds 3, section 2.1](https://drafts.csswg.org/css-backgrounds-3/#layering)).
/// `background-image` decides how many layers there are; the other lists
/// are as the cascade left them, and Paint repeats or ignores their values
/// to match it, as the specification says.
struct BackgroundGroup: Hashable, Sendable {
  var clip = [BackgroundBox.borderBox]
  var color = StyleColor.transparent
  var image = [BackgroundImage.none]
  var origin = [BackgroundBox.paddingBox]
  var position = [BackgroundPosition.topLeft]
  var repeatStyle = [BackgroundRepeat.repeat]
  var size = [BackgroundSize.auto]

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    clip = try container.value(of: .backgroundClip, default: clip)
    color = try container.value(of: .backgroundColor, default: color)
    image = try container.value(of: .backgroundImage, default: image)
    origin = try container.value(of: .backgroundOrigin, default: origin)
    position = try container.value(of: .backgroundPosition, default: position)
    repeatStyle = try container.value(of: .backgroundRepeat, default: repeatStyle)
    size = try container.value(of: .backgroundSize, default: size)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(clip, as: .backgroundClip, unless: initial.clip)
    try container.encode(color, as: .backgroundColor, unless: initial.color)
    try container.encode(image, as: .backgroundImage, unless: initial.image)
    try container.encode(origin, as: .backgroundOrigin, unless: initial.origin)
    try container.encode(position, as: .backgroundPosition, unless: initial.position)
    try container.encode(repeatStyle, as: .backgroundRepeat, unless: initial.repeatStyle)
    try container.encode(size, as: .backgroundSize, unless: initial.size)
  }
}

extension ComputedStyle {
  /// `background-clip`, per layer. Initial value: `border-box`.
  public var backgroundClip: [BackgroundBox] {
    get { background.value.clip }
    set { background.value.clip = newValue }
  }

  /// `background-color`. Initial value: `transparent`.
  public var backgroundColor: StyleColor {
    get { background.value.color }
    set { background.value.color = newValue }
  }

  /// `background-image`, per layer, the first on top. Initial value:
  /// `none`.
  public var backgroundImage: [BackgroundImage] {
    get { background.value.image }
    set { background.value.image = newValue }
  }

  /// `background-origin`, per layer. Initial value: `padding-box`.
  public var backgroundOrigin: [BackgroundBox] {
    get { background.value.origin }
    set { background.value.origin = newValue }
  }

  /// `background-position`, per layer. Initial value: `0% 0%`.
  public var backgroundPosition: [BackgroundPosition] {
    get { background.value.position }
    set { background.value.position = newValue }
  }

  /// `background-repeat`, per layer. Initial value: `repeat`.
  public var backgroundRepeat: [BackgroundRepeat] {
    get { background.value.repeatStyle }
    set { background.value.repeatStyle = newValue }
  }

  /// `background-size`, per layer. Initial value: `auto`.
  public var backgroundSize: [BackgroundSize] {
    get { background.value.size }
    set { background.value.size = newValue }
  }
}
