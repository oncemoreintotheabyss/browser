/// One command of `shape()` or `path()`. Each starts where the one before
/// it ended.
///
/// [CSS Shapes 1, section 3.1.1](https://drafts.csswg.org/css-shapes-1/#typedef-shape-command)
///
/// In JSON: one key naming the command, holding its members keyed by name:
/// `{ "line": { "end": { "point": [10, 10], "isRelative": false } } }`, and
/// `{ "close": {} }`.
public enum ShapeCommand: Sendable, Hashable, Codable {
  /// Part of an ellipse.
  case arc(end: ShapeEndPoint, ellipse: ShapeArcEllipse)

  /// Back to where the subpath started, joining its ends.
  case close

  /// A cubic Bézier curve, or a quadratic one when `second` is nil.
  case curve(end: ShapeEndPoint, first: ShapeControlPoint, second: ShapeControlPoint?)

  /// `hline`: a line to the horizontal offset, at the same height.
  case horizontalLine(offset: LengthPercentage, isRelative: Bool)

  case line(end: ShapeEndPoint)

  /// Starts a subpath and draws nothing.
  case move(end: ShapeEndPoint)

  /// A Bézier curve whose first control point reflects the last one of the
  /// curve before it: a cubic one whose second control point is `control`,
  /// or a quadratic one when that is nil.
  case smooth(end: ShapeEndPoint, control: ShapeControlPoint?)

  /// `vline`: a line to the vertical offset, straight up or down.
  case verticalLine(offset: LengthPercentage, isRelative: Bool)
}

/// `<command-end-point>`: where a command ends.
public struct ShapeEndPoint: Sendable, Hashable, Codable {
  /// The point, as rightward and downward offsets. Percentages are of the
  /// reference box's width and height, relative or not.
  public var point: BackgroundPosition

  /// Whether the offsets are from the command's start (`by`) rather than
  /// the reference box's top-left corner (`to`).
  public var isRelative: Bool

  public init(_ point: BackgroundPosition, isRelative: Bool = false) {
    self.point = point
    self.isRelative = isRelative
  }
}

/// `<control-point>`: a control point of a curve.
public struct ShapeControlPoint: Sendable, Hashable, Codable {
  /// What the offsets are from: `origin` is the reference box's top-left
  /// corner. When a control point has no `from`, that is `origin` in a
  /// command with `to` and `start` in one with `by`.
  public enum Anchor: String, Sendable, Hashable, Codable, CaseIterable {
    case end
    case origin
    case start
  }

  public var point: BackgroundPosition
  public var anchor: Anchor

  public init(_ point: BackgroundPosition, from anchor: Anchor) {
    self.point = point
    self.anchor = anchor
  }
}

/// The ellipse an `<arc-command>` follows, and which of the two ellipses and
/// two ways around that reach the command's end it takes.
///
/// The radii may be negative or too small to reach: SVG 2 says what is
/// drawn then ([section 9.5.1](https://svgwg.org/svg2-draft/paths.html#ArcOutOfRangeParameters)).
public struct ShapeArcEllipse: Sendable, Hashable, Codable {
  public var horizontalRadius: LengthPercentage

  /// Nil when only one radius was given: both are then that one, whose
  /// percentages are of the reference box's direction-agnostic size.
  public var verticalRadius: LengthPercentage?

  /// `cw` rather than `ccw`: SVG's sweep flag.
  public var isClockwise: Bool

  /// `large` rather than `small`: SVG's large arc flag.
  public var isLarge: Bool

  /// How far the ellipse is turned clockwise, in degrees.
  public var rotation: Double

  public init(
    horizontalRadius: LengthPercentage, verticalRadius: LengthPercentage? = nil,
    isClockwise: Bool = false, isLarge: Bool = false, rotation: Double = 0
  ) {
    self.horizontalRadius = horizontalRadius
    self.verticalRadius = verticalRadius
    self.isClockwise = isClockwise
    self.isLarge = isLarge
    self.rotation = rotation
  }
}
