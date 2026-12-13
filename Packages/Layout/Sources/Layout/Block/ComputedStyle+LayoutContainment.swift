import StyleOutput

/// Whether layout containment applies to a box.
///
/// [CSS Containment 2, section 3.3](https://drafts.csswg.org/css-contain-2/#containment-layout):
/// the box establishes an independent formatting context, is the
/// containing block for absolutely and fixed positioned descendants, and
/// "is treated as having no baseline". It has no effect when "the element
/// does not generate a principal box", when "its principal box is an
/// internal table box other than a table-cell", when "its principal box is
/// an internal ruby box", or when "its principal box is a non-atomic
/// inline-level box".
extension ComputedStyle {
  var containsLayout: Bool {
    guard contain.layout else { return false }
    switch display {
    case .box(let outside, let inside, _): return !(outside == .inline && inside == .flow)
    case .contents, .none: return false
    case .layoutInternal(let tablePart):
      return tablePart == .tableCell || tablePart == .tableCaption
    }
  }
}
