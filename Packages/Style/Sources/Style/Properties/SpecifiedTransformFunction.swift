import StyleOutput

/// One 2D transform function of a specified `transform`: as computed
/// (`StyleOutput.TransformFunction`), except that a translation's lengths
/// are not resolved yet. Numbers and angles are resolved when parsed.
///
/// [CSS Transforms 1, section 9](https://drafts.csswg.org/css-transforms-1/#two-d-transform-functions)
public enum SpecifiedTransformFunction: Sendable, Hashable {
  case matrix(TransformMatrix)
  /// A clockwise rotation, in degrees.
  case rotate(degrees: Double)
  case scale(horizontal: Double, vertical: Double)
  /// Skews along the x and y axes, in degrees.
  case skew(horizontal: Double, vertical: Double)
  case translate(horizontal: SpecifiedLength, vertical: SpecifiedLength)
}
