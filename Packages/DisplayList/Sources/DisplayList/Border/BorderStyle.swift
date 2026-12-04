/// How one side of a ``Border`` is drawn: the CSS `border-style` values
/// that draw something.
///
/// CSS `none` and `hidden` have no case: a side that draws nothing has a
/// width of zero.
public enum BorderStyle: String, Sendable, Hashable, Codable {
  /// A series of short line segments.
  case dashed

  /// A series of round dots.
  case dotted

  /// Two parallel lines with a gap between them.
  case double

  /// Looks carved into the surface.
  case groove

  /// Makes the box look sunk into the surface.
  case inset

  /// Makes the box look raised from the surface.
  case outset

  /// Looks raised from the surface.
  case ridge

  /// One unbroken line.
  case solid
}
