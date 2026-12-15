/// Which edge of its static-position rectangle an absolutely positioned box
/// whose insets are both `auto` is placed by, on one axis.
///
/// [CSS Positioned Layout 3, section 4.1](https://drafts.csswg.org/css-position-3/#resolving-insets):
/// "If both inset properties in a given axis are auto, then, depending on
/// the box's self-alignment property in the relevant axis: for self-start
/// alignment or its equivalent: Set its start-edge inset property to the
/// static position, and its end-edge inset property to zero. for self-end
/// alignment or its equivalent: Set its end-edge inset property to the
/// static position, and its start-edge inset property to zero."
enum StaticAlignment: Hashable, Sendable {
  case start
  case end
}
