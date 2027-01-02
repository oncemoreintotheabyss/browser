import StyleOutput

/// The `text-overflow` of the lines in a block container, and the element it
/// is set on, which their ellipses take their style from.
struct LineOverflow: Hashable, Sendable {
  var node: StyledNodeID
  var value: TextOverflow

  /// The `text-overflow` in effect in `box`'s lines: its own, or, in an
  /// anonymous block, that of the block container around it. Nil when it
  /// hides nothing: on `clip`, or where the box does not clip its overflow.
  ///
  /// [CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow):
  /// it applies "when inline content overflows its line box edge in the
  /// inline progression direction" of a block container "that has overflow
  /// other than visible", and for anonymous ones "the value of the property
  /// that applies is the one on the non anonymous box."
  init?(of box: Box) {
    if let inherited = box.lineOverflow {
      self = inherited
      return
    }
    guard let node = box.node, box.style.overflowX != .visible, box.style.textOverflow != .clip
    else { return nil }
    self.node = node
    value = box.style.textOverflow
  }
}
