import DisplayList
import Foundation
import StyleOutput

/// The commands of `shape()` or `path()`, drawn one after another.
///
/// [CSS Shapes 1, section 3.1.1](https://drafts.csswg.org/css-shapes-1/#typedef-shape-command)
struct ShapeCommandDrawing {
  /// The reference box.
  let box: Rectangle

  private var builder: MotionPathBuilder

  /// The last command's curve and its last control point, for the
  /// `smooth` command that may follow.
  private var lastControl: (point: Point, isCubic: Bool)?

  init(box: Rectangle, start: Point) {
    self.box = box
    builder = MotionPathBuilder(at: start)
  }

  var path: MotionPath { builder.path }

  mutating func draw(_ command: ShapeCommand) {
    let previous = lastControl
    lastControl = nil
    switch command {
    case .arc(let end, let ellipse):
      builder.arc(
        to: point(end), radii: radii(of: ellipse), rotation: ellipse.rotation,
        isLarge: ellipse.isLarge, isClockwise: ellipse.isClockwise)
    case .close: builder.close()
    case .curve(let end, let first, let second):
      curve(to: point(end), control(first, end: end), second.map { control($0, end: end) })
    case .horizontalLine(let offset, let isRelative):
      let across = offset.resolved(against: box.size.width)
      let from = isRelative ? builder.current.x : box.origin.x
      builder.line(to: Point(x: from + across, y: builder.current.y))
    case .line(let end): builder.line(to: point(end))
    case .move(let end): builder.move(to: point(end))
    case .smooth(let end, let second):
      let isCubic = second != nil
      let reflected = previous.flatMap { $0.isCubic == isCubic ? reflected($0.point) : nil }
      curve(
        to: point(end), reflected ?? builder.current, second.map { control($0, end: end) })
    case .verticalLine(let offset, let isRelative):
      let down = offset.resolved(against: box.size.height)
      let from = isRelative ? builder.current.y : box.origin.y
      builder.line(to: Point(x: builder.current.x, y: from + down))
    }
  }

  private mutating func curve(to end: Point, _ first: Point, _ second: Point?) {
    if let second {
      builder.curve(first, second, to: end)
    } else {
      builder.curve(first, to: end)
    }
    lastControl = (second ?? first, second != nil)
  }

  /// `point` on the other side of where the path is.
  private func reflected(_ point: Point) -> Point {
    Point(x: 2 * builder.current.x - point.x, y: 2 * builder.current.y - point.y)
  }

  private func point(_ end: ShapeEndPoint) -> Point {
    offset(end.point, from: end.isRelative ? builder.current : box.origin)
  }

  private func control(_ control: ShapeControlPoint, end: ShapeEndPoint) -> Point {
    let from =
      switch control.anchor {
      case .end: point(end)
      case .origin: box.origin
      case .start: builder.current
      }
    return offset(control.point, from: from)
  }

  private func offset(_ position: BackgroundPosition, from origin: Point) -> Point {
    Point(
      x: origin.x + position.horizontal.resolved(against: box.size.width),
      y: origin.y + position.vertical.resolved(against: box.size.height))
  }

  private func radii(of ellipse: ShapeArcEllipse) -> Size {
    guard let vertical = ellipse.verticalRadius else {
      let agnostic = hypot(box.size.width, box.size.height) / 2.squareRoot()
      let radius = ellipse.horizontalRadius.resolved(against: agnostic)
      return Size(width: radius, height: radius)
    }
    return Size(
      width: ellipse.horizontalRadius.resolved(against: box.size.width),
      height: vertical.resolved(against: box.size.height))
  }
}
