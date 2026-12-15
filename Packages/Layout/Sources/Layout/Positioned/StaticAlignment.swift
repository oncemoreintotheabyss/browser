/// Which edge of its static-position rectangle an absolutely positioned box
/// whose insets are both `auto` is placed by, on one axis.
///
/// [CSS Positioned Layout 3, section 4.1](https://drafts.csswg.org/css-position-3/#resolving-insets):
/// "If both inset properties in a given axis are auto, then, depending on
/// the box's self-alignment property in the relevant axis: for self-start
/// alignment or its equivalent: Set its start-edge inset property to the
/// static position, and its end-edge inset property to zero. for self-end
/// alignment or its equivalent: Set its end-edge inset property to the
/// static position, and its start-edge inset property to zero. for center
/// alignment: Let start distance be the distance from the center of its
/// static-position rectangle to the start edge of its containing block, and
/// end distance be the distance from the center of its static-position
/// rectangle to the end edge of its containing block. Let half distance be
/// the minimum of start distance and end distance. Set its start-edge inset
/// property to start distance minus half distance, and its end-edge inset
/// property to end distance minus half distance."
///
/// The box is then aligned in the space those insets leave, at its start,
/// end, or center.
enum StaticAlignment: Hashable, Sendable {
  case start
  case center
  case end
}
