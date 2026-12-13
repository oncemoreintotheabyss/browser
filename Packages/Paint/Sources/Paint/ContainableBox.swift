import Layout
import StyleOutput

/// The boxes layout and paint containment can apply to.
///
/// [CSS Containment 2, sections 3.3 and 3.5](https://drafts.csswg.org/css-contain-2/#containment-layout):
/// both "have no effect" on "an internal table box other than a
/// table-cell, or an internal ruby box, or a non-atomic inline-level box".
/// A ruby box is not told apart, since there is no ruby display type yet.
enum ContainableBox {
  static func accepts(_ kind: BoxFragmentKind, style: ComputedStyle) -> Bool {
    guard kind != .inline else { return false }
    guard case .layoutInternal(let tablePart) = style.display else { return true }
    return tablePart == .tableCell || tablePart == .tableCaption
  }
}
