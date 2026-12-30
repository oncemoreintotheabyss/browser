extension OffsetPath: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .path(.ray(var ray), let box):
      ray.position = ray.position?.scaled(by: factor)
      return .path(.ray(ray), box: box)
    case .path(.shape(let shape), let box):
      return .path(.shape(shape.scaled(by: factor)), box: box)
    case .none, .path: return self
    }
  }
}

extension BasicShape: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .circle(var shape):
      shape.radius = shape.radius.scaled(by: factor)
      shape.position = shape.position?.scaled(by: factor)
      return .circle(shape)
    case .ellipse(var shape):
      shape.horizontalRadius = shape.horizontalRadius.scaled(by: factor)
      shape.verticalRadius = shape.verticalRadius.scaled(by: factor)
      shape.position = shape.position?.scaled(by: factor)
      return .ellipse(shape)
    case .inset(let shape): return .inset(shape.scaled(by: factor))
    case .path(var shape):
      shape.commands = shape.commands.scaled(by: factor)
      return .path(shape)
    case .polygon(var shape):
      shape.rounding *= factor
      shape.vertices = shape.vertices.scaled(by: factor)
      return .polygon(shape)
    case .shape(var shape):
      shape.start = shape.start.scaled(by: factor)
      shape.commands = shape.commands.scaled(by: factor)
      return .shape(shape)
    }
  }
}

extension InsetShape: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(
      top: top.scaled(by: factor), right: right.scaled(by: factor),
      bottom: bottom.scaled(by: factor), left: left.scaled(by: factor),
      corners: Corners(
        topLeft: corners.topLeft.scaled(by: factor),
        topRight: corners.topRight.scaled(by: factor),
        bottomRight: corners.bottomRight.scaled(by: factor),
        bottomLeft: corners.bottomLeft.scaled(by: factor)))
  }
}

extension ShapeArcEllipse: LengthScalable {
  func scaled(by factor: Double) -> Self {
    var ellipse = self
    ellipse.horizontalRadius = horizontalRadius.scaled(by: factor)
    ellipse.verticalRadius = verticalRadius?.scaled(by: factor)
    return ellipse
  }
}

extension ShapeCommand: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .arc(let end, let ellipse):
      .arc(end: end.scaled(by: factor), ellipse: ellipse.scaled(by: factor))
    case .close: self
    case .curve(let end, let first, let second):
      .curve(
        end: end.scaled(by: factor), first: first.scaled(by: factor),
        second: second?.scaled(by: factor))
    case .horizontalLine(let offset, let isRelative):
      .horizontalLine(offset: offset.scaled(by: factor), isRelative: isRelative)
    case .line(let end): .line(end: end.scaled(by: factor))
    case .move(let end): .move(end: end.scaled(by: factor))
    case .smooth(let end, let control):
      .smooth(end: end.scaled(by: factor), control: control?.scaled(by: factor))
    case .verticalLine(let offset, let isRelative):
      .verticalLine(offset: offset.scaled(by: factor), isRelative: isRelative)
    }
  }
}

extension ShapeControlPoint: LengthScalable {
  func scaled(by factor: Double) -> Self { Self(point.scaled(by: factor), from: anchor) }
}

extension ShapeEndPoint: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(point.scaled(by: factor), isRelative: isRelative)
  }
}

extension ShapeRadius: LengthScalable {
  func scaled(by factor: Double) -> Self {
    guard case .lengthPercentage(let value) = self else { return self }
    return .lengthPercentage(value.scaled(by: factor))
  }
}
