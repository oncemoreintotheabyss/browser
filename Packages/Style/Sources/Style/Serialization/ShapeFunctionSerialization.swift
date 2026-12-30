import StyleOutput

/// A computed `shape()` as CSS text, each part left out when it is what the
/// grammar takes it to be without it.
enum ShapeFunctionSerialization {
  static func text(of shape: ShapeFunction) -> String {
    let start =
      BasicShapeSerialization.fillRule(shape.fillRule, separator: " ") + "from "
      + BasicShapeSerialization.position(shape.start)
    return "shape(\(([start] + shape.commands.map(command)).joined(separator: ", ")))"
  }

  private static func command(_ command: ShapeCommand) -> String {
    switch command {
    case .arc(let end, let ellipse): "arc " + endPoint(end) + arc(ellipse)
    case .close: "close"
    case .curve(let end, let first, let second):
      "curve " + endPoint(end) + " with " + control(first, of: end)
        + (second.map { " / " + control($0, of: end) } ?? "")
    case .horizontalLine(let offset, let isRelative): "hline " + axis(offset, isRelative)
    case .line(let end): "line " + endPoint(end)
    case .move(let end): "move " + endPoint(end)
    case .smooth(let end, let control):
      "smooth " + endPoint(end) + (control.map { " with " + self.control($0, of: end) } ?? "")
    case .verticalLine(let offset, let isRelative): "vline " + axis(offset, isRelative)
    }
  }

  private static func endPoint(_ end: ShapeEndPoint) -> String {
    (end.isRelative ? "by " : "to ") + BasicShapeSerialization.position(end.point)
  }

  private static func axis(_ offset: LengthPercentage, _ isRelative: Bool) -> String {
    (isRelative ? "by " : "to ") + ComputedValueSerialization.lengthPercentage(offset)
  }

  private static func control(_ control: ShapeControlPoint, of end: ShapeEndPoint) -> String {
    let point = BasicShapeSerialization.position(control.point)
    let omitted = end.isRelative ? ShapeControlPoint.Anchor.start : .origin
    return control.anchor == omitted ? point : point + " from " + control.anchor.rawValue
  }

  private static func arc(_ ellipse: ShapeArcEllipse) -> String {
    let radii = [ellipse.horizontalRadius, ellipse.verticalRadius].compactMap(\.self)
      .map(ComputedValueSerialization.lengthPercentage)
    return " of " + radii.joined(separator: " ") + (ellipse.isClockwise ? " cw" : "")
      + (ellipse.isLarge ? " large" : "")
      + (ellipse.rotation == 0
        ? "" : " rotate \(ComputedValueSerialization.number(ellipse.rotation))deg")
  }
}
