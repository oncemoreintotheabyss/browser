/// The Unicode Line Breaking Algorithm, UAX #14, rules LB4 to LB31, for
/// the boundary between two units.
///
/// The rules are applied in the order the annex gives them and the first
/// that matches decides. Each group of rules is one function, in an
/// extension in its own file, that answers nil when none of its rules
/// match.
struct LineBreakRules {
  let units: [LineBreakUnit]

  /// What the rules say about breaking before the unit at `position`.
  /// `position` is from 1 to `units.count - 1`.
  func opportunity(before position: Int) -> LineBreakOpportunity {
    let boundary = Boundary(units: units, position: position)
    return hardBreakRule(boundary)
      ?? spaceRule(boundary)
      ?? atomicInlineRule(boundary)
      ?? joiningRule(boundary)
      ?? punctuationRule(boundary)
      ?? quotationRule(boundary)
      ?? hyphenRule(boundary)
      ?? numberRule(boundary)
      ?? wordRule(boundary)
      ?? .allowed
  }

  /// A position between two units, with the context the rules look at.
  struct Boundary {
    let units: [LineBreakUnit]

    /// The index of the unit after the boundary.
    let position: Int

    /// The unit before the boundary.
    var before: LineBreakUnit { units[position - 1] }

    /// The unit after the boundary.
    var after: LineBreakUnit { units[position] }

    /// The class of the unit `offset` places from the unit after the
    /// boundary: 0 is that unit, -1 the unit before the boundary. Nil
    /// beyond either end of the text.
    func breakClass(at offset: Int) -> LineBreakClass? {
      unit(at: offset)?.breakClass
    }

    /// The unit `offset` places from the unit after the boundary.
    func unit(at offset: Int) -> LineBreakUnit? {
      let index = position + offset
      return units.indices.contains(index) ? units[index] : nil
    }

    /// The index of the last unit before the boundary that is not a
    /// space: what a rule written `X SP* ×` calls X. Nil when only spaces
    /// come before.
    var indexBeforeSpaces: Int? {
      units[..<position].lastIndex { $0.breakClass != .space }
    }
  }
}
