import DisplayList
import StyleOutput

/// Where an absolutely positioned box would have been in normal flow: its
/// static position.
///
/// [CSS 2, section 10.3.7](https://drafts.csswg.org/css2/#abs-non-replaced-width):
/// "The static position for 'left' is the distance from the left edge of
/// the containing block to the left margin edge of a hypothetical box that
/// would have been the first box of the element if its 'position' property
/// had been 'static' and 'float' had been 'none'." Section 10.6.4 says the
/// same of 'top' and the top margin edge.
///
/// The containing block is not laid out yet when the static position is
/// found, and fragments are relative to their parents, so the static
/// position is left in the fragment tree as a placeholder: an empty block
/// fragment for the box's node, where its first box would have started.
/// Whatever moves the fragments around it later (relative positioning,
/// floats settling, `text-align`) moves it too. ``AbsolutePositioning``
/// takes every placeholder out again and lays the box out in its place.
///
/// A placeholder from a block container's block flow is as wide as the
/// container's content box, so its left edge is the static position for
/// `left` and its right edge the one for `right`. One from a line is a
/// point at the top of the line box.
enum StaticPosition {
  /// The placeholder for the box of `node`, at `rectangle` in its parent
  /// fragment.
  static func placeholder(for node: StyledNodeID, at rectangle: Rectangle) -> Fragment {
    .box(BoxFragment(kind: .block, node: node, borderBox: rectangle))
  }
}

extension BlockFlow {
  /// Puts down the static position of an absolutely positioned child whose
  /// containing block in normal flow is `width` wide: where the next child
  /// would go, below the margins gathered so far, collapsed.
  ///
  /// The box would have been a block, whose own top margin might have
  /// collapsed with those margins; the static position is the top of the
  /// hypothetical box's margin, so it does not count its own (section
  /// 10.6.4 adds it). Where the margins still collapse with the container's
  /// top margin, they end above the container, and the static position is
  /// the top of its content box.
  mutating func addStaticPosition(of node: StyledNodeID, width: Double) {
    let top = isAtUnsettledTop ? 0 : cursor + pending.resolved
    let rectangle = Rectangle(
      left: contentOrigin.x,
      top: contentOrigin.y + top,
      width: width,
      height: 0
    )
    fragments.append(StaticPosition.placeholder(for: node, at: rectangle))
  }
}
