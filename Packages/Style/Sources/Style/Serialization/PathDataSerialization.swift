import StyleOutput

/// The commands of a computed `path()` as SVG path data: one letter per
/// command, lowercase when it is relative and `Z` always uppercase, and one
/// space between everything, as web-platform-tests' `path-function-computed.html`
/// expects.
enum PathDataSerialization {
  static func text(of commands: [ShapeCommand]) -> String {
    commands.map(text).joined(separator: " ")
  }

  private static func text(of command: ShapeCommand) -> String {
    switch command {
    case .arc(let end, let ellipse): arc(end, ellipse)
    case .close: "Z"
    case .curve(let end, let first, nil):
      written("Q", end.isRelative, point(first.point) + point(end.point))
    case .curve(let end, let first, let second?):
      written("C", end.isRelative, point(first.point) + point(second.point) + point(end.point))
    case .horizontalLine(let offset, let isRelative):
      written("H", isRelative, [offset.resolved(against: 0)])
    case .line(let end): written("L", end.isRelative, point(end.point))
    case .move(let end): written("M", end.isRelative, point(end.point))
    case .smooth(let end, nil): written("T", end.isRelative, point(end.point))
    case .smooth(let end, let control?):
      written("S", end.isRelative, point(control.point) + point(end.point))
    case .verticalLine(let offset, let isRelative):
      written("V", isRelative, [offset.resolved(against: 0)])
    }
  }

  private static func arc(_ end: ShapeEndPoint, _ ellipse: ShapeArcEllipse) -> String {
    let vertical = ellipse.verticalRadius ?? ellipse.horizontalRadius
    return written(
      "A", end.isRelative,
      [
        ellipse.horizontalRadius.resolved(against: 0), vertical.resolved(against: 0),
        ellipse.rotation, ellipse.isLarge ? 1 : 0, ellipse.isClockwise ? 1 : 0,
      ] + point(end.point))
  }

  private static func written(_ letter: String, _ isRelative: Bool, _ numbers: [Double]) -> String {
    let letter = isRelative ? letter.lowercased() : letter
    return ([letter] + numbers.map(ComputedValueSerialization.number)).joined(separator: " ")
  }

  /// A point's offsets, which are always pixels in path data.
  private static func point(_ point: BackgroundPosition) -> [Double] {
    [point.horizontal.resolved(against: 0), point.vertical.resolved(against: 0)]
  }
}
