import StyleOutput

/// One layer's specified value of a background layer property:
/// `background-image`, `-position-x`, `-position-y`, `-size`, `-repeat`,
/// `-attachment`, `-origin`, or `-clip`, and of `object-position`. A
/// declaration of one of them is a list of these, all of one kind
/// (`SpecifiedValue.backgroundLayers`).
public enum BackgroundLayerValue: Sendable, Hashable {
  case attachment(BackgroundAttachment)
  case box(BackgroundBox)
  /// A `background-clip`, which may also be `border-area` or `text`.
  case clip(BackgroundClip)
  /// A gradient, whose lengths are computed later.
  case gradient(SpecifiedGradient)
  /// `none` or an image by URL.
  case image(BackgroundImage)
  /// One axis of a position: a `background-position-x` or `-y`.
  case offset(PositionOffset)
  case position(horizontal: PositionOffset, vertical: PositionOffset)
  case repeatStyle(BackgroundRepeat)
  case size(SpecifiedBackgroundSize)
}

/// One axis of a `<bg-position>`: an offset from the near edge (left or
/// top) or from the far edge (right or bottom). `center` is 50% from the
/// near edge. A logical offset (`x-start`, `y-end`) is from the axis's
/// start edge, or from its end edge when `isFromFarEdge`, until the
/// element's writing mode says which physical edge that is.
public struct PositionOffset: Sendable, Hashable {
  public var isFromFarEdge: Bool
  public var isLogical: Bool
  public var offset: SpecifiedLength

  public init(isFromFarEdge: Bool = false, isLogical: Bool = false, offset: SpecifiedLength) {
    self.isFromFarEdge = isFromFarEdge
    self.isLogical = isLogical
    self.offset = offset
  }

  static let near = Self(offset: .percent(0))
  static let center = Self(offset: .percent(50))
  static let far = Self(offset: .percent(100))
}

/// A specified `<bg-size>`: a nil width or height is `auto`.
public enum SpecifiedBackgroundSize: Sendable, Hashable {
  case contain
  case cover
  case explicit(width: SpecifiedLength?, height: SpecifiedLength?)
}
