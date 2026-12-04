/// CSS Text's rule for atomic inlines, which is not Unicode's: "For
/// Web-compatibility there is a soft wrap opportunity before and after each
/// replaced element or other atomic inline, even when adjacent to a
/// character that would normally suppress them, including U+00A0 NO-BREAK
/// SPACE. However, with the exception of U+00A0 NO-BREAK SPACE, there must
/// be no soft wrap opportunity between atomic inlines and adjacent
/// characters belonging to the Unicode GL, WJ, or ZWJ line breaking
/// classes", <https://drafts.csswg.org/css-text-3/#line-break-details>.
///
/// It comes after the hard break and space rules (LB4 to LB8a), which CSS
/// keeps: no break before a space or after a zero width joiner. Combining
/// marks never attach to an atomic inline, and CSS never breaks inside a
/// typographic character unit, so a mark on either side keeps the break
/// away as well.
extension LineBreakRules {
  func atomicInlineRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let before = boundary.before
    let after = boundary.after
    guard before.isAtomicInline || after.isAtomicInline else { return nil }

    if before.endsWithMark || after.isDetachedMark {
      return .prohibited
    }
    return Self.glues(before) || Self.glues(after) ? .prohibited : .allowed
  }

  /// GL other than U+00A0, or WJ.
  private static func glues(_ unit: LineBreakUnit) -> Bool {
    switch unit.breakClass {
    case .glue: !unit.isNoBreakSpace
    case .wordJoiner: true
    default: false
    }
  }
}
