import DisplayList
import Foundation

/// Draws a ``MotionPath`` command by command, each from where the last ended.
struct MotionPathBuilder {
  private(set) var path = MotionPath()

  /// Where the last command ended.
  private(set) var current: Point

  /// Where the subpath started, which closing it goes back to.
  private var subpathStart: Point

  init(at start: Point) {
    path.start = start
    current = start
    subpathStart = start
  }

  mutating func move(to point: Point) {
    if path.segments.isEmpty { path.start = point }
    current = point
    subpathStart = point
    path.isClosed = false
  }

  mutating func line(to end: Point) {
    add(MotionSegment(from: current, to: end))
  }

  mutating func curve(_ first: Point, _ second: Point, to end: Point) {
    add(MotionSegment(from: current, first, second, to: end))
  }

  /// A quadratic Bézier curve, as the cubic one it equals.
  mutating func curve(_ control: Point, to end: Point) {
    func towardsControl(_ point: Point) -> Point {
      Point(
        x: point.x + (control.x - point.x) * 2 / 3, y: point.y + (control.y - point.y) * 2 / 3)
    }
    curve(towardsControl(current), towardsControl(end), to: end)
  }

  mutating func close() {
    if current != subpathStart { line(to: subpathStart) }
    path.isClosed = true
  }

  private mutating func add(_ segment: MotionSegment) {
    path.segments.append(segment)
    path.isClosed = false
    current = segment.end
  }

  // MARK: - Ellipses

  /// Part of an ellipse from `start` degrees through `sweep`, clockwise
  /// when positive, 0 being its rightmost point before it is turned by
  /// `rotation`; a curve for each quarter or less.
  mutating func ellipse(
    center: Point, radii: Size, start: Double, sweep: Double, rotation: Double = 0
  ) {
    let count = max(1, Int((abs(sweep) / 90 - 1e-9).rounded(.up)))
    let step = sweep / Double(count) * .pi / 180
    let handle = 4 / 3 * tan(step / 4)
    let turn = rotation * .pi / 180
    func placed(_ across: Double, _ down: Double) -> Point {
      let horizontal = across * radii.width
      let vertical = down * radii.height
      return Point(
        x: center.x + horizontal * cos(turn) - vertical * sin(turn),
        y: center.y + horizontal * sin(turn) + vertical * cos(turn))
    }
    for index in 0..<count {
      let first = start * .pi / 180 + step * Double(index)
      let last = first + step
      curve(
        placed(cos(first) - handle * sin(first), sin(first) + handle * cos(first)),
        placed(cos(last) + handle * sin(last), sin(last) - handle * cos(last)),
        to: placed(cos(last), sin(last)))
    }
  }

  /// SVG's elliptical arc from the current point to `end`.
  ///
  /// [SVG 2, appendix B.2](https://svgwg.org/svg2-draft/implnote.html#ArcImplementationNotes)
  mutating func arc(
    to end: Point, radii: Size, rotation: Double, isLarge: Bool, isClockwise: Bool
  ) {
    guard end != current else { return }
    guard radii.width != 0, radii.height != 0 else { return line(to: end) }
    let turn = rotation * .pi / 180
    let halfAcross = (current.x - end.x) / 2
    let halfDown = (current.y - end.y) / 2
    let across = cos(turn) * halfAcross + sin(turn) * halfDown
    let down = -sin(turn) * halfAcross + cos(turn) * halfDown
    var width = abs(radii.width)
    var height = abs(radii.height)
    // Radii too small to reach are scaled up until they just do.
    let reach = across * across / (width * width) + down * down / (height * height)
    if reach > 1 {
      width *= reach.squareRoot()
      height *= reach.squareRoot()
    }
    let spread = width * width * down * down + height * height * across * across
    let excess = max(0, width * width * height * height - spread)
    let factor = (excess / spread).squareRoot() * (isLarge == isClockwise ? -1 : 1)
    let center = (across: factor * width * down / height, down: -factor * height * across / width)
    let first = atan2((down - center.down) / height, (across - center.across) / width)
    let last = atan2((-down - center.down) / height, (-across - center.across) / width)
    var sweep = (last - first) * 180 / .pi
    if isClockwise, sweep < 0 { sweep += 360 }
    if !isClockwise, sweep > 0 { sweep -= 360 }
    ellipse(
      center: Point(
        x: cos(turn) * center.across - sin(turn) * center.down + (current.x + end.x) / 2,
        y: sin(turn) * center.across + cos(turn) * center.down + (current.y + end.y) / 2),
      radii: Size(width: width, height: height), start: first * 180 / .pi, sweep: sweep,
      rotation: rotation)
  }
}
