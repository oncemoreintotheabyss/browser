/// Counts the line boxes of a line-clamp container's block formatting
/// context, and says when layout is past its clamp point.
///
/// [CSS Overflow 4, section 5.2](https://drafts.csswg.org/css-overflow-4/#max-lines):
/// the clamp point is "the first clamp opportunity after its Nth descendant
/// in-flow line box", and "Only line boxes in the same block formatting
/// context are counted: the contents of descendants that establish
/// independent formatting contexts are skipped over while counting line
/// boxes." So it travels with that context's floats, in ``FloatContext``, and
/// a box laid out twice to find its place counts its lines once.
struct LineClamp: Hashable, Sendable {
  /// How many lines show.
  let limit: Int

  /// How many line boxes are done.
  var count = 0

  /// Whether an in-flow box comes after the block being laid out, or after
  /// one it is in. Then there is a clamp opportunity after its last line: "A
  /// point between two in-flow block-level sibling boxes".
  var isFollowed = false

  /// Whether what is laid out now comes after the clamp point, and so is
  /// visually suppressed.
  var isPassed = false
}

extension FloatContext {
  /// Whether what is laid out now comes after the clamp point of the line-clamp
  /// container this is the context of.
  var isPastClampPoint: Bool { lineClamp?.isPassed ?? false }
}
