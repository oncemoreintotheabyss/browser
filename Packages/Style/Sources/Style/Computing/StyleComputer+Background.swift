import StyleOutput

extension StyleComputer {
  /// The background layer properties: each layer's value computed, the
  /// list kept as long as it was declared.
  ///
  /// `background-position-x` and `-y` compute to a `<length-percentage>`
  /// from the near edge: an offset from the far edge `o` is `100% - o`,
  /// and a logical edge is the physical one the writing mode puts it on.
  /// `background-size` lengths compute to pixels.
  func computeBackground(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard case .backgroundLayers(let values) = value else { return }
    let context = lengths(of: style)
    switch property {
    case .backgroundAttachment:
      style.update(\.backgroundAttachment, to: values.compactMap(Self.attachment))
    case .backgroundClip: style.update(\.backgroundClip, to: values.compactMap(Self.clip))
    case .backgroundImage:
      style.update(\.backgroundImage, to: values.compactMap { Self.image($0, context) })
    case .backgroundOrigin: style.update(\.backgroundOrigin, to: values.compactMap(Self.box))
    case .backgroundPositionX:
      let offsets = values.compactMap { LogicalPosition.physicalX($0, in: style) }
      style.update(\.backgroundPositionX, to: offsets.map { Self.offset($0, context) })
    case .backgroundPositionY:
      let offsets = values.compactMap { LogicalPosition.physicalY($0, in: style) }
      style.update(\.backgroundPositionY, to: offsets.map { Self.offset($0, context) })
    case .backgroundRepeat:
      style.update(\.backgroundRepeat, to: values.compactMap(Self.repeatStyle))
    case .backgroundSize:
      style.update(\.backgroundSize, to: values.compactMap { Self.size($0, context) })
    case .objectPosition:
      let physical = values.first.map { LogicalPosition.physical($0, in: style) }
      guard let position = physical.flatMap({ Self.position($0, context) }) else { return }
      style.update(\.objectPosition, to: position)
    default: break
    }
  }

  private static func attachment(_ value: BackgroundLayerValue) -> BackgroundAttachment? {
    guard case .attachment(let attachment) = value else { return nil }
    return attachment
  }

  private static func box(_ value: BackgroundLayerValue) -> BackgroundBox? {
    guard case .box(let box) = value else { return nil }
    return box
  }

  private static func clip(_ value: BackgroundLayerValue) -> BackgroundClip? {
    guard case .clip(let clip) = value else { return nil }
    return clip
  }

  private static func image(_ value: BackgroundLayerValue, _ context: LengthContext)
    -> BackgroundImage?
  {
    switch value {
    case .image(let image): image
    case .gradient(let gradient): .gradient(computed(gradient, context))
    default: nil
    }
  }

  private static func repeatStyle(_ value: BackgroundLayerValue) -> BackgroundRepeat? {
    guard case .repeatStyle(let repeatStyle) = value else { return nil }
    return repeatStyle
  }

  private static func position(_ value: BackgroundLayerValue, _ context: LengthContext)
    -> BackgroundPosition?
  {
    guard case .position(let horizontal, let vertical) = value else { return nil }
    return BackgroundPosition(
      horizontal: offset(horizontal, context), vertical: offset(vertical, context))
  }

  static func offset(_ offset: PositionOffset, _ context: LengthContext)
    -> LengthPercentage
  {
    let fromNear = context.lengthPercentage(offset.offset)
    guard offset.isFromFarEdge else { return fromNear }
    switch fromNear {
    case .length(let pixels): return .calculation(pixels: -pixels, percent: 100)
    case .percentage(let percent): return .percentage(percent: 100 - percent)
    case .calculation(let pixels, let percent):
      return .calculation(pixels: -pixels, percent: 100 - percent)
    case .expression(let expression):
      return .expression(.sum([.percentage(100), .negate(expression)]))
    }
  }

  private static func size(_ value: BackgroundLayerValue, _ context: LengthContext)
    -> BackgroundSize?
  {
    guard case .size(let size) = value else { return nil }
    switch size {
    case .contain: return .contain
    case .cover: return .cover
    case .explicit(let width, let height):
      func computed(_ length: SpecifiedLength?) -> LengthPercentageOrAuto {
        length.map { .lengthPercentage(context.lengthPercentage($0)) } ?? .auto
      }
      return .explicit(width: computed(width), height: computed(height))
    }
  }
}
