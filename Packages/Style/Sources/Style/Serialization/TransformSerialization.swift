import StyleOutput

/// `transform` as `getComputedStyle()` resolves it: `none`, or the list
/// multiplied out into one `matrix(a, b, c, d, e, f)` (CSS Transforms 1,
/// section 8, and CSSOM's resolved value of `transform`).
///
/// A translation's percentage needs the element's reference box, which
/// only layout knows; it is resolved against a box of no size, so it
/// moves nothing.
enum TransformSerialization {
  static func computedValue(of functions: [TransformFunction]) -> String {
    guard !functions.isEmpty else { return "none" }
    let product = functions.reduce(TransformMatrix.identity) {
      $0.multiplied(by: $1.matrix(referenceWidth: 0, referenceHeight: 0))
    }
    let entries = product.entries.map(number).joined(separator: ", ")
    return "matrix(\(entries))"
  }

  /// The two offsets of `transform-origin`, then its depth when there is one.
  /// Its resolved value is in pixels, but only layout knows the reference box
  /// a percentage is of, so one stays.
  static func origin(_ origin: TransformOrigin) -> String {
    let position = [origin.horizontal, origin.vertical].map(
      ComputedValueSerialization.lengthPercentage)
    let depth = origin.depth == 0 ? [] : [ComputedValueSerialization.pixels(origin.depth)]
    return (position + depth).joined(separator: " ")
  }

  /// A matrix entry as `ComputedValueSerialization` writes numbers, with
  /// what rounds to zero written `0`, never `-0`.
  private static func number(_ value: Double) -> String {
    let rounded = (value * 10_000).rounded() / 10_000
    return ComputedValueSerialization.number(rounded == 0 ? 0 : value)
  }
}
