/// A `<length>` or `<length-percentage>` as written: a sum of amounts in
/// units, plus a percentage.
///
/// A plain `2em` is one term; `calc(50% - 2em + 4px)` is three. Keeping the
/// sum unresolved until the computed value is what CSS Values 4, section
/// 10.10, asks of `calc()`: relative units resolve against the element the
/// value ends up on, not the rule it was written in.
public struct SpecifiedLength: Sendable, Hashable {
  /// The amount of each unit, in the order the units first appeared.
  public var terms: [Term]

  /// The percentage, or nil when the value has none. `calc(10px + 0%)`
  /// has a percentage of 0, which is not the same as having none: it still
  /// computes to a `LengthPercentage.calculation`.
  public var percentage: Double?

  /// One unit and its amount.
  public struct Term: Sendable, Hashable {
    public var value: Double
    public var unit: LengthUnit

    public init(value: Double, unit: LengthUnit) {
      self.value = value
      self.unit = unit
    }
  }

  public init(terms: [Term] = [], percentage: Double? = nil) {
    self.terms = terms
    self.percentage = percentage
  }

  /// A single amount in one unit.
  public init(_ value: Double, _ unit: LengthUnit) {
    self.init(terms: [Term(value: value, unit: unit)])
  }

  /// A percentage and nothing else.
  public static func percent(_ value: Double) -> Self {
    Self(percentage: value)
  }

  /// Zero pixels, which is also what a unitless `0` is.
  public static let zero = Self(0, .pixels)

  /// The sum of two values.
  static func + (lhs: Self, rhs: Self) -> Self {
    var sum = lhs
    for term in rhs.terms {
      if let index = sum.terms.firstIndex(where: { $0.unit == term.unit }) {
        sum.terms[index].value += term.value
      } else {
        sum.terms.append(term)
      }
    }
    if let percentage = rhs.percentage {
      sum.percentage = (sum.percentage ?? 0) + percentage
    }
    return sum
  }

  /// The value with every part multiplied by `factor`.
  static func * (lhs: Self, factor: Double) -> Self {
    Self(
      terms: lhs.terms.map { Term(value: $0.value * factor, unit: $0.unit) },
      percentage: lhs.percentage.map { $0 * factor }
    )
  }
}
