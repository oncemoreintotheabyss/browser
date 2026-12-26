/// The background properties. None of them inherit.
///
/// Every property but `background-color` is a list, one value per layer,
/// the first layer on top
/// ([CSS Backgrounds 3, section 2.1](https://drafts.csswg.org/css-backgrounds-3/#layering)).
/// `background-image` decides how many layers there are; the other lists
/// are as the cascade left them, and Paint repeats or ignores their values
/// to match it, as the specification says.
struct BackgroundGroup: Hashable, Sendable {
  var attachment = [BackgroundAttachment.scroll]
  var clip = [BackgroundClip.borderBox]
  var color = StyleColor.transparent
  var image = [BackgroundImage.none]
  var origin = [BackgroundBox.paddingBox]
  var positionX = [LengthPercentage.percentage(percent: 0)]
  var positionY = [LengthPercentage.percentage(percent: 0)]
  var repeatStyle = [BackgroundRepeat.repeat]
  var size = [BackgroundSize.auto]

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    attachment = try container.value(of: .backgroundAttachment, default: attachment)
    clip = try container.value(of: .backgroundClip, default: clip)
    color = try container.value(of: .backgroundColor, default: color)
    image = try container.value(of: .backgroundImage, default: image)
    origin = try container.value(of: .backgroundOrigin, default: origin)
    positionX = try container.value(of: .backgroundPositionX, default: positionX)
    positionY = try container.value(of: .backgroundPositionY, default: positionY)
    repeatStyle = try container.value(of: .backgroundRepeat, default: repeatStyle)
    size = try container.value(of: .backgroundSize, default: size)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(attachment, as: .backgroundAttachment, unless: initial.attachment)
    try container.encode(clip, as: .backgroundClip, unless: initial.clip)
    try container.encode(color, as: .backgroundColor, unless: initial.color)
    try container.encode(image, as: .backgroundImage, unless: initial.image)
    try container.encode(origin, as: .backgroundOrigin, unless: initial.origin)
    try container.encode(positionX, as: .backgroundPositionX, unless: initial.positionX)
    try container.encode(positionY, as: .backgroundPositionY, unless: initial.positionY)
    try container.encode(repeatStyle, as: .backgroundRepeat, unless: initial.repeatStyle)
    try container.encode(size, as: .backgroundSize, unless: initial.size)
  }
}

extension ComputedStyle {
  /// `background-attachment`, per layer. Initial value: `scroll`.
  public var backgroundAttachment: [BackgroundAttachment] {
    get { background.value.attachment }
    set { background.value.attachment = newValue }
  }

  /// `background-clip`, per layer. Initial value: `border-box`.
  public var backgroundClip: [BackgroundClip] {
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

  /// `background-position-x`, per layer: the distance of the image's left
  /// edge from the positioning area's, a percentage `p` putting the point
  /// `p` of the way across the image at `p` of the way across the area.
  /// Keywords and edge offsets are already percentages and sums (`right
  /// 10px` is `calc(100% - 10px)`, `x-start` the physical edge it names).
  /// Initial value: `0%`.
  ///
  /// [CSS Backgrounds 4](https://drafts.csswg.org/css-backgrounds-4/#propdef-background-position-x)
  public var backgroundPositionX: [LengthPercentage] {
    get { background.value.positionX }
    set { background.value.positionX = newValue }
  }

  /// `background-position-y`, per layer, as `backgroundPositionX` is from
  /// the top edge. Initial value: `0%`.
  public var backgroundPositionY: [LengthPercentage] {
    get { background.value.positionY }
    set { background.value.positionY = newValue }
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
