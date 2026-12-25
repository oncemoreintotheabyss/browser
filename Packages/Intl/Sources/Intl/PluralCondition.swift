/// A plural rule's condition in UTS 35's syntax: relations joined by `and`,
/// those joined by `or`. An empty condition, `other`'s, is always true.
///
/// UTS 35, Plural rules syntax: <https://unicode.org/reports/tr35/tr35-numbers.html#Plural_rules_syntax>
struct PluralCondition: Sendable {
  /// `operand [% modulus] (= | !=) ranges`, such as `i % 10 = 2..4`.
  struct Relation: Sendable {
    var operand: Character
    var modulus: Int?
    var isNegated: Bool
    var ranges: [ClosedRange<Int>]

    func isTrue(of operands: PluralOperands) -> Bool {
      let value = operands.value(of: operand, modulo: modulus)
      let isInRanges = value.map { value in ranges.contains { $0.contains(value) } } ?? false
      return isInRanges != isNegated
    }
  }

  /// Each `and` condition's relations; the condition is true if all of one
  /// of them are.
  var alternatives: [[Relation]]

  /// The condition `text` writes, or nil if it does not follow the syntax.
  init?(_ text: String) {
    var alternatives: [[Relation]] = []
    for alternative in text.split(separator: " or ") {
      var relations: [Relation] = []
      for relation in alternative.split(separator: " and ") {
        guard let parsed = Self.relation(String(relation)) else { return nil }
        relations.append(parsed)
      }
      alternatives.append(relations)
    }
    self.alternatives = alternatives
  }

  func isTrue(of operands: PluralOperands) -> Bool {
    alternatives.isEmpty || alternatives.contains { $0.allSatisfy { $0.isTrue(of: operands) } }
  }

  private static func relation(_ text: String) -> Relation? {
    var tokens = text.split(separator: " ").map(String.init)
    guard tokens.count == 3 || tokens.count == 5, tokens[0].count == 1,
      let operand = tokens[0].first
    else { return nil }
    var modulus: Int?
    if tokens.count == 5 {
      guard tokens[1] == "%", let value = Int(tokens[2]), value > 0 else { return nil }
      modulus = value
      tokens.removeSubrange(1...2)
    }
    guard tokens[1] == "=" || tokens[1] == "!=", let ranges = Self.ranges(tokens[2]) else {
      return nil
    }
    return Relation(
      operand: operand, modulus: modulus, isNegated: tokens[1] == "!=", ranges: ranges)
  }

  /// `2..4,7,9` as ranges.
  private static func ranges(_ text: String) -> [ClosedRange<Int>]? {
    var ranges: [ClosedRange<Int>] = []
    for item in text.split(separator: ",") {
      let bounds = item.split(separator: ".", omittingEmptySubsequences: true).compactMap {
        Int($0)
      }
      guard (1...2).contains(bounds.count), bounds[0] <= bounds[bounds.count - 1] else {
        return nil
      }
      ranges.append(bounds[0]...bounds[bounds.count - 1])
    }
    return ranges.isEmpty ? nil : ranges
  }
}
