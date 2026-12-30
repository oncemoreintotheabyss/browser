import StyleOutput

/// `inset()`, `rect()`, and `xywh()`, all read into the `inset()` they
/// equal ([CSS Shapes 1, section 3.3](https://drafts.csswg.org/css-shapes-1/#basic-shape-computed-values)):
/// "Given `rect(t r b l)`, the equivalent function is `inset(t calc(100% -
/// r) calc(100% - b) l)`. Given `xywh(x y w h)`, the equivalent function is
/// `inset(y calc(100% - x - w) calc(100% - y - h) x)`."
struct InsetShapeGrammar {
  let lengths: ShapeLengths

  func shape(named name: String, _ cursor: inout ValueCursor) -> InsetShape? {
    let sides =
      switch name {
      case "inset": inset(&cursor)
      case "rect": rect(&cursor)
      default: xywh(&cursor)
      }
    guard var shape = sides else { return nil }
    if cursor.consumeKeyword("round") {
      guard let corners = corners(&cursor) else { return nil }
      shape.corners = corners
    }
    return shape
  }

  /// `inset( <length-percentage>{1,4} … )`, spread as `margin` spreads.
  private func inset(_ cursor: inout ValueCursor) -> InsetShape? {
    var values: [LengthPercentage] = []
    while values.count < 4, let value = lengths.lengthPercentage(&cursor) { values.append(value) }
    guard let top = values.first else { return nil }
    let right = values.count > 1 ? values[1] : top
    return InsetShape(
      top: top, right: right, bottom: values.count > 2 ? values[2] : top,
      left: values.count > 3 ? values[3] : right)
  }

  /// `rect( [ <length-percentage> | auto ]{4} … )`: `auto` is that edge of
  /// the reference box.
  private func rect(_ cursor: inout ValueCursor) -> InsetShape? {
    var values: [LengthPercentage?] = []
    for _ in 0..<4 {
      if cursor.consumeKeyword("auto") {
        values.append(nil)
      } else {
        guard let value = lengths.lengthPercentage(&cursor) else { return nil }
        values.append(value)
      }
    }
    let edge = LengthPercentage.percentage(percent: 0)
    return InsetShape(
      top: values[0] ?? edge, right: values[1].map { Self.rest(after: [$0]) } ?? edge,
      bottom: values[2].map { Self.rest(after: [$0]) } ?? edge, left: values[3] ?? edge)
  }

  /// `xywh( <length-percentage>{2} <length-percentage [0,∞]>{2} … )`.
  private func xywh(_ cursor: inout ValueCursor) -> InsetShape? {
    guard let origin = lengths.coordinatePair(&cursor),
      let width = lengths.nonNegativeLengthPercentage(&cursor),
      let height = lengths.nonNegativeLengthPercentage(&cursor)
    else { return nil }
    return InsetShape(
      top: origin.vertical, right: Self.rest(after: [origin.horizontal, width]),
      bottom: Self.rest(after: [origin.vertical, height]), left: origin.horizontal)
  }

  /// `<'border-radius'>`, the last of the arguments.
  private func corners(_ cursor: inout ValueCursor) -> InsetShape.Corners? {
    guard let values = BorderRadiusProperties.shorthand(&cursor) else { return nil }
    let radii = values.map(radius)
    return InsetShape.Corners(
      topLeft: radii[0], topRight: radii[1], bottomRight: radii[2], bottomLeft: radii[3])
  }

  private func radius(_ value: DeclaredValue) -> CornerRadius {
    func computed(_ length: SpecifiedLength) -> LengthPercentage {
      lengths.context.lengthPercentage(length).clampedToNonNegative
    }
    switch value {
    case .specified(.length(let length)): return CornerRadius(computed(length))
    case .specified(.lengthPair(let horizontal, let vertical)):
      return CornerRadius(horizontal: computed(horizontal), vertical: computed(vertical))
    default: return .zero
    }
  }

  /// `calc(100% - …)`: what `values` leave of the reference box.
  private static func rest(after values: [LengthPercentage]) -> LengthPercentage {
    var pixels = 0.0
    var percent = 100.0
    var expressions: [CalculationExpression] = []
    for value in values {
      switch value {
      case .length(let length): pixels -= length
      case .percentage(let percentage): percent -= percentage
      case .calculation(let length, let percentage):
        pixels -= length
        percent -= percentage
      case .expression(let expression): expressions.append(.negate(expression))
      }
    }
    guard expressions.isEmpty else {
      return .expression(.sum([.percentage(percent), .pixels(pixels)] + expressions))
    }
    return pixels == 0
      ? .percentage(percent: percent) : .calculation(pixels: pixels, percent: percent)
  }
}
