import Layout
import StyleOutput

/// Whether paint containment applies to a box.
///
/// [CSS Containment 2, section 3.5](https://drafts.csswg.org/css-contain-2/#paint-containment):
/// `contain: paint` (and `content` and `strict`, which include it) clips the
/// box's contents to its overflow clip edge "as if overflow: visible was
/// changed to overflow: clip at used value", and makes the box a stacking
/// context. It "has no effect" on "an internal table box other than a
/// table-cell, or an internal ruby box, or a non-atomic inline-level box".
enum PaintContainment {
  static func applies(to kind: BoxFragmentKind, style: ComputedStyle) -> Bool {
    guard style.contain.paint, kind != .inline else { return false }
    guard case .layoutInternal(let tablePart) = style.display else { return true }
    return tablePart == .tableCell || tablePart == .tableCaption
  }
}
