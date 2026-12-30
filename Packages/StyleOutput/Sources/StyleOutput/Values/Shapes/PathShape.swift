/// `path()`: SVG path data, as the ``ShapeCommand``s it equals.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#funcdef-basic-shape-path):
/// "A `path()` can be easily converted to a `shape()`", so whoever draws
/// one draws both. Every length is in pixels from the reference box's
/// top-left corner, control points included: relative ones, of a relative
/// command, are from the command's start.
///
/// In JSON: `{ "fillRule": "nonzero", "commands": […] }`.
public struct PathShape: Sendable, Hashable, Codable {
  public var fillRule: FillRule

  /// The commands, the first a `move`; one that is relative is from the
  /// top-left corner.
  public var commands: [ShapeCommand]

  public init(fillRule: FillRule = .nonzero, commands: [ShapeCommand]) {
    self.fillRule = fillRule
    self.commands = commands
  }
}
