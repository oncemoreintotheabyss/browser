/// The type of a calculation: CSS Typed OM 1, "Numeric Value Typing", as
/// CSS Values 4, section 10.9, uses it to type-check math functions.
///
/// A type is an exponent per base type (`1px * 1px` is length²) and a
/// percent hint, which says what type the calculation's percentages stand
/// for once they are resolved.
struct CalculationType: Hashable, Sendable {
  /// The base types, in the order the Typed OM lists them.
  enum BaseType: Int, CaseIterable, Sendable {
    case length
    case angle
    case time
    case frequency
    case resolution
    case flex
    case percent
  }

  /// What a type matches, once it matches anything (section 10.9: "These
  /// categories are mutually exclusive").
  enum Category: Equatable, Sendable {
    case number
    case percentage
    case dimension(BaseType)
  }

  private(set) var exponents = [Int](repeating: 0, count: BaseType.allCases.count)
  private(set) var percentHint: BaseType?

  /// `<number>` and `<integer>`: the empty map.
  static let number = Self()

  /// "Create a type" from a base type.
  init(_ base: BaseType? = nil, percentHint: BaseType? = nil) {
    if let base { exponents[base.rawValue] = 1 }
    self.percentHint = percentHint
  }

  /// The type of a `<percentage>` in a context whose percentages resolve
  /// against `resolvedAgainst` (section 10.9: the other type with a percent
  /// hint of that type, or percent itself).
  static func percentage(resolvedAgainst base: BaseType?) -> Self {
    guard let base, base != .percent else { return Self(.percent, percentHint: .percent) }
    return Self(base, percentHint: base)
  }

  /// Whether the calculation holds a percentage: "its type is «[ "percent"
  /// → 1 ]», or its type's percent hint is non-null".
  var containsPercentage: Bool {
    percentHint != nil || exponents[BaseType.percent.rawValue] != 0
  }

  /// The production the type matches, or nil when it matches none.
  var category: Category? {
    let nonZero = BaseType.allCases.filter { exponents[$0.rawValue] != 0 }
    if nonZero.isEmpty {
      return percentHint == nil || percentHint == .percent ? .number : nil
    }
    guard nonZero.count == 1, exponents[nonZero[0].rawValue] == 1 else { return nil }
    if nonZero[0] == .percent {
      return percentHint == nil || percentHint == .percent ? .percentage : nil
    }
    guard percentHint == nil || percentHint == nonZero[0] else { return nil }
    return .dimension(nonZero[0])
  }

  /// Whether the type is a number once its percentages are resolved: no
  /// exponent left, whatever the percent hint. `100% / 100px` in a width
  /// is one, though its hint keeps it from matching `<number>` itself.
  var isNumberOnceResolved: Bool {
    exponents.allSatisfy { $0 == 0 }
  }

  /// "Apply the percent hint" `hint` to a type without one.
  private mutating func applyPercentHint(_ hint: BaseType) {
    percentHint = hint
    guard hint != .percent else { return }
    exponents[hint.rawValue] += exponents[BaseType.percent.rawValue]
    exponents[BaseType.percent.rawValue] = 0
  }

  /// Step 2 of adding and multiplying: hints that differ fail; a hint on
  /// one side is applied to the other.
  private static func reconcileHints(_ first: inout Self, _ second: inout Self) -> Bool {
    switch (first.percentHint, second.percentHint) {
    case (let left?, let right?): return left == right
    case (let left?, nil): second.applyPercentHint(left)
    case (nil, let right?): first.applyPercentHint(right)
    case (nil, nil): break
    }
    return true
  }

  /// "Add two types", or nil for failure.
  static func adding(_ first: Self, _ second: Self) -> Self? {
    var left = first
    var right = second
    guard reconcileHints(&left, &right) else { return nil }
    if left.exponents == right.exponents { return left }
    let percent = BaseType.percent.rawValue
    let hasPercent = left.exponents[percent] != 0 || right.exponents[percent] != 0
    let hasOther = BaseType.allCases.contains {
      $0 != .percent && (left.exponents[$0.rawValue] != 0 || right.exponents[$0.rawValue] != 0)
    }
    guard hasPercent, hasOther else { return nil }
    for hint in BaseType.allCases where hint != .percent {
      var hintedLeft = left
      var hintedRight = right
      hintedLeft.applyPercentHint(hint)
      hintedRight.applyPercentHint(hint)
      if hintedLeft.exponents == hintedRight.exponents { return hintedLeft }
    }
    return nil
  }

  /// "Multiply two types", or nil for failure.
  static func multiplying(_ first: Self, _ second: Self) -> Self? {
    var left = first
    var right = second
    guard reconcileHints(&left, &right) else { return nil }
    for base in BaseType.allCases {
      left.exponents[base.rawValue] += right.exponents[base.rawValue]
    }
    return left
  }

  /// "Invert a type": every exponent negated, the percent hint kept.
  var inverted: Self {
    var result = self
    result.exponents = exponents.map { -$0 }
    return result
  }

  /// "Make a type consistent" with `input`: the base's hint, or the
  /// input's when the base has none; nil when both have different hints.
  func madeConsistent(with input: Self) -> Self? {
    if let hint = percentHint, let other = input.percentHint, hint != other { return nil }
    var result = self
    if result.percentHint == nil { result.percentHint = input.percentHint }
    return result
  }
}
