/// `shape()`: a path whose commands take lengths and percentages.
///
/// [CSS Shapes 1, section 3.1.1](https://drafts.csswg.org/css-shapes-1/#shape-function)
///
/// In JSON: `{ "fillRule": "nonzero", "start": [x, y], "commands": […] }`.
public struct ShapeFunction: Sendable, Hashable, Codable {
  public var fillRule: FillRule

  /// The point after `from`, where the first command starts.
  public var start: BackgroundPosition

  public var commands: [ShapeCommand]

  public init(
    fillRule: FillRule = .nonzero, start: BackgroundPosition, commands: [ShapeCommand]
  ) {
    self.fillRule = fillRule
    self.start = start
    self.commands = commands
  }
}
