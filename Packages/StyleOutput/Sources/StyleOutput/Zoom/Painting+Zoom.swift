extension BackgroundImage: LengthScalable {
  /// An image named by URL is not scaled here: its natural size is with the
  /// tree's images, and is multiplied by the style's `zoom` where it is
  /// drawn.
  func scaled(by factor: Double) -> Self {
    switch self {
    case .gradient(.conic(var gradient)):
      gradient.position = gradient.position.scaled(by: factor)
      return .gradient(.conic(gradient))
    case .gradient(.linear(var gradient)):
      gradient.stops = gradient.stops.scaled(by: factor)
      return .gradient(.linear(gradient))
    case .gradient(.radial(var gradient)):
      gradient.position = gradient.position.scaled(by: factor)
      gradient.size = gradient.size.scaled(by: factor)
      gradient.stops = gradient.stops.scaled(by: factor)
      return .gradient(.radial(gradient))
    case .none, .url: return self
    }
  }
}

extension BackgroundPosition: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(horizontal: horizontal.scaled(by: factor), vertical: vertical.scaled(by: factor))
  }
}

extension BackgroundSize: LengthScalable {
  func scaled(by factor: Double) -> Self {
    guard case .explicit(let width, let height) = self else { return self }
    return .explicit(width: width.scaled(by: factor), height: height.scaled(by: factor))
  }
}

extension ColorStop: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(color: color, position: position?.scaled(by: factor))
  }
}

extension CornerRadius: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(horizontal: horizontal.scaled(by: factor), vertical: vertical.scaled(by: factor))
  }
}

extension OffsetAnchor: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .position(let position) = self { .position(position.scaled(by: factor)) } else { self }
  }
}

extension OffsetPosition: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .position(let position) = self { .position(position.scaled(by: factor)) } else { self }
  }
}

extension RadialGradient.Size: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .closestCorner, .closestSide, .farthestCorner, .farthestSide: self
    case .radii(let horizontal, let vertical):
      .radii(horizontal: horizontal.scaled(by: factor), vertical: vertical.scaled(by: factor))
    case .radius(let pixels): .radius(pixels * factor)
    }
  }
}

extension OverflowClipMargin: LengthScalable {
  func scaled(by factor: Double) -> Self { Self(box: box, offset: offset * factor) }
}

extension Shadow: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(
      offsetX: offsetX * factor, offsetY: offsetY * factor, blur: blur * factor,
      spread: spread * factor, color: color, isInset: isInset)
  }
}

extension TransformOrigin: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(
      horizontal: horizontal.scaled(by: factor), vertical: vertical.scaled(by: factor),
      depth: depth * factor)
  }
}

extension TransformFunction: LengthScalable {
  /// The translation of a `matrix()` is in pixels too.
  func scaled(by factor: Double) -> Self {
    switch self {
    case .matrix(var matrix):
      matrix.m41 *= factor
      matrix.m42 *= factor
      return .matrix(matrix)
    case .rotate, .scale, .skew: return self
    case .translate(let horizontal, let vertical):
      return .translate(
        horizontal: horizontal.scaled(by: factor), vertical: vertical.scaled(by: factor))
    }
  }
}
