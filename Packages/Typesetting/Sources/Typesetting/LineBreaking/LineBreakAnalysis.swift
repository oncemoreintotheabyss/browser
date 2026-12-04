/// The Unicode Line Breaking Algorithm, UAX #14, for a whole text: what
/// the rules say about every position between two characters.
///
/// This is the untailored algorithm except for the one choice
/// ``LineBreakUnitBuilder`` offers. CSS's `white-space`, `word-break`,
/// `overflow-wrap`, and `line-break` are applied on top of it, by
/// ``BreakOpportunityFinder``.
struct LineBreakAnalysis {
  /// How characters become units: rules LB1, LB9, and LB10.
  var unitBuilder = LineBreakUnitBuilder()

  /// What the rules say about each position.
  ///
  /// - Returns: One more entry than there are scalars. Entry `i` is about
  ///   breaking before scalar `i`. Entry 0 is always prohibited (rule LB2)
  ///   and, unless the text is empty, the last entry is always mandatory
  ///   (rule LB3).
  func opportunities(in scalars: [Unicode.Scalar]) -> [LineBreakOpportunity] {
    var opportunities = [LineBreakOpportunity](repeating: .prohibited, count: scalars.count + 1)
    guard !scalars.isEmpty else { return opportunities }

    let units = unitBuilder.units(of: scalars)
    let rules = LineBreakRules(units: units)
    for position in units.indices.dropFirst() {
      opportunities[units[position].index] = rules.opportunity(before: position)
    }
    opportunities[scalars.count] = .mandatory
    return opportunities
  }
}
