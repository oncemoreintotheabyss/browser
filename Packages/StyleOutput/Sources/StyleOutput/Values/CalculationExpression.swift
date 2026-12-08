/// A math function that holds a percentage inside a part that is not
/// linear, such as `min(50%, 300px)`: what `LengthPercentage.expression`
/// carries for layout to evaluate once it knows what the percentage is of.
///
/// [CSS Values and Units 4, section 10](https://drafts.csswg.org/css-values-4/#math)
///
/// Leaves are numbers, lengths in CSS pixels (every relative unit already
/// resolved), and percentages. Only the functions that can take a
/// percentage and need no more than arithmetic are here; Style rejects
/// a percentage anywhere else, and evaluates every part without one.
///
/// In JSON a length is a bare number of pixels, `{ "number": 2 }` a
/// number, `{ "percent": 50 }` a percentage, and each function an object
/// of one key: `{ "sum": […] }`, `{ "product": […] }`, `{ "negate": … }`,
/// `{ "invert": … }`, `{ "min": […] }`, `{ "max": […] }`,
/// `{ "clamp": { "min": …, "value": …, "max": … } }` (either bound may be
/// left out, for `none`), `{ "round": { "strategy": "nearest", "value": …,
/// "step": … } }`, `{ "mod": { "value": …, "step": … } }`, `{ "rem": … }`
/// likewise, `{ "hypot": […] }`, `{ "abs": … }`, and `{ "sign": … }`.
public indirect enum CalculationExpression: Sendable, Hashable {
  case number(Double)
  case pixels(Double)
  case percentage(Double)
  case sum([CalculationExpression])
  case product([CalculationExpression])
  case negate(CalculationExpression)
  case invert(CalculationExpression)
  case minimum([CalculationExpression])
  case maximum([CalculationExpression])
  /// `clamp()`; a nil bound is `none`.
  case clamp(
    minimum: CalculationExpression?, value: CalculationExpression, maximum: CalculationExpression?)
  case round(RoundingStrategy, value: CalculationExpression, step: CalculationExpression)
  case modulo(value: CalculationExpression, step: CalculationExpression)
  case remainder(value: CalculationExpression, step: CalculationExpression)
  case hypot([CalculationExpression])
  case absolute(CalculationExpression)
  case sign(CalculationExpression)

  /// `<rounding-strategy>`, section 10.3. The raw values are the keywords.
  public enum RoundingStrategy: String, Sendable, Hashable, Codable, CaseIterable {
    case downward = "down"
    case nearest
    case toZero = "to-zero"
    case upward = "up"
  }

  /// The largest length a calculation resolves to: an infinite one is
  /// clamped to it (Chromium's largest layout unit, which Style uses too).
  public static let largestLength = 33_554_428.0

  /// The children of a function, in order; none for a leaf.
  var children: [CalculationExpression] {
    switch self {
    case .number, .pixels, .percentage: []
    case .sum(let nodes), .product(let nodes), .minimum(let nodes), .maximum(let nodes),
      .hypot(let nodes):
      nodes
    case .negate(let node), .invert(let node), .absolute(let node), .sign(let node): [node]
    case .clamp(let minimum, let value, let maximum): [minimum, value, maximum].compactMap(\.self)
    case .round(_, let value, let step), .modulo(let value, let step),
      .remainder(let value, let step):
      [value, step]
    }
  }

  /// Whether a percentage is anywhere in the expression.
  public var hasPercentage: Bool {
    if case .percentage = self { return true }
    return children.contains(where: \.hasPercentage)
  }

  /// The value in CSS pixels with percentages taken of `reference`,
  /// censored as a top-level calculation is (section 10.9.2): NaN and a
  /// signed zero are 0, and an infinity is `largestLength`.
  public func resolved(against reference: Double) -> Double {
    let value = evaluated(percentBasis: reference)
    if value.isNaN || value == 0 { return 0 }
    return min(max(value, -Self.largestLength), Self.largestLength)
  }

  /// The value with IEEE-754 semantics inside the tree (section 10.9.2).
  func evaluated(percentBasis basis: Double) -> Double {
    let values = children.map { $0.evaluated(percentBasis: basis) }
    switch self {
    case .number(let value), .pixels(let value): return value
    case .percentage(let percent): return basis * percent / 100
    case .sum: return values.dropFirst().reduce(values.first ?? 0, +)
    case .product: return values.dropFirst().reduce(values.first ?? 1, *)
    case .negate: return -values[0]
    case .invert: return 1 / values[0]
    case .minimum: return values.reduce(.infinity, CalculationArithmetic.lesser)
    case .maximum: return values.reduce(-.infinity, CalculationArithmetic.greater)
    case .clamp(let minimum, _, let maximum):
      return CalculationArithmetic.clamp(
        minimum: minimum?.evaluated(percentBasis: basis),
        value: values[minimum == nil ? 0 : 1],
        maximum: maximum?.evaluated(percentBasis: basis))
    case .round(let strategy, _, _):
      return CalculationArithmetic.round(strategy, values[0], values[1])
    case .modulo: return CalculationArithmetic.modulus(values[0], values[1], isModulo: true)
    case .remainder: return CalculationArithmetic.modulus(values[0], values[1], isModulo: false)
    case .hypot: return CalculationArithmetic.hypot(values)
    case .absolute:
      return values[0].isNaN ? .nan : (values[0].sign == .plus ? values[0] : -values[0])
    case .sign:
      let value = values[0]
      return value.isNaN ? .nan : value > 0 ? 1 : value < 0 ? -1 : value
    }
  }
}
