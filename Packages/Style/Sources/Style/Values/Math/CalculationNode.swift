/// A calculation tree: CSS Values 4, section 10.10, "Internal
/// Representation".
///
/// What is left of a math function that cannot be resolved while parsing,
/// because it holds a relative length (`min(1em, 20px)`), as plain data.
/// Leaves are numbers, lengths in their own units, other dimensions in
/// their canonical unit (degrees, seconds, hertz, dots per pixel), and
/// percentages. Angles meet the trigonometric functions through explicit
/// products with π/180 and 180/π, so the functions themselves work in
/// radians.
public indirect enum CalculationNode: Sendable, Hashable {
  case number(Double)
  case length(Double, LengthUnit)
  /// A dimension other than a length, in its canonical unit.
  case dimension(Double, CanonicalUnit)
  case percentage(Double)
  case sum([CalculationNode])
  case product([CalculationNode])
  case negate(CalculationNode)
  case invert(CalculationNode)
  case minimum([CalculationNode])
  case maximum([CalculationNode])
  /// `clamp()`; a nil bound is `none`.
  case clamp(minimum: CalculationNode?, value: CalculationNode, maximum: CalculationNode?)
  case round(RoundingStrategy, CalculationNode, CalculationNode)
  case modulo(CalculationNode, CalculationNode)
  case remainder(CalculationNode, CalculationNode)
  case hypot([CalculationNode])
  case unary(UnaryFunction, CalculationNode)
  case binary(BinaryFunction, CalculationNode, CalculationNode)
  /// `progress()` of CSS Values 5: where `value` is between `start` and
  /// `end`, as a number, clamped to [0, 1] unless `no-clamp` was given.
  case progress(
    value: CalculationNode, start: CalculationNode, end: CalculationNode, isClamped: Bool)

  /// The canonical unit of each dimension other than `<length>` (CSS
  /// Values 4, section 7, and `fr`). The raw values are the units.
  public enum CanonicalUnit: String, Sendable, Hashable, CaseIterable {
    case degrees = "deg"
    case dotsPerPixel = "dppx"
    case flex = "fr"
    case hertz = "hz"
    case seconds = "s"
  }

  /// `<rounding-strategy>`: section 10.3. The raw values are the keywords.
  public enum RoundingStrategy: String, Sendable, Hashable, CaseIterable {
    case downward = "down"
    case nearest
    case toZero = "to-zero"
    case upward = "up"
  }

  /// The math functions of one argument, sections 10.4 to 10.6.
  public enum UnaryFunction: String, Sendable, Hashable, CaseIterable {
    case abs
    case acos
    case asin
    case atan
    case cos
    case exp
    case sign
    case sin
    case sqrt
    case tan
  }

  /// The math functions of two arguments, sections 10.4 and 10.5.
  public enum BinaryFunction: String, Sendable, Hashable, CaseIterable {
    case atan2
    case log
    case pow
  }

  /// The node's children, in order.
  var children: [CalculationNode] {
    switch self {
    case .number, .length, .dimension, .percentage: []
    case .sum(let nodes), .product(let nodes), .minimum(let nodes), .maximum(let nodes),
      .hypot(let nodes):
      nodes
    case .negate(let node), .invert(let node), .unary(_, let node): [node]
    case .clamp(let minimum, let value, let maximum): [minimum, value, maximum].compactMap(\.self)
    case .progress(let value, let start, let end, _): [value, start, end]
    case .round(_, let first, let second), .modulo(let first, let second),
      .remainder(let first, let second), .binary(_, let first, let second):
      [first, second]
    }
  }

  /// Whether a percentage is anywhere in the tree.
  var containsPercentage: Bool {
    if case .percentage = self { return true }
    return children.contains(where: \.containsPercentage)
  }

  /// Whether a length whose size depends on the element is anywhere in
  /// the tree.
  var containsRelativeLength: Bool {
    if case .length(_, let unit) = self { return unit.pixelsPerUnit == nil }
    return children.contains(where: \.containsRelativeLength)
  }
}
