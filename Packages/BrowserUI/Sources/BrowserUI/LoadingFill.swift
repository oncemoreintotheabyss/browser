import CoreGraphics

/// How much of the address field's background the loading fill covers,
/// from the leading edge, as a page loads.
struct LoadingFill: Equatable {
  /// The share of the field covered, from `0.0` to `1.0`.
  let fraction: Double

  init(progress: Double) {
    fraction = min(max(progress, 0), 1)
  }

  /// The fill's width in a field `fieldWidth` wide.
  func width(in fieldWidth: CGFloat) -> CGFloat {
    fieldWidth * fraction
  }

  /// Whether the change to `next` is animated. A fill only grows during a
  /// load; one that shrinks is a new load starting where the last one ended,
  /// and jumps back instead of sliding.
  func animates(to next: Self) -> Bool {
    next.fraction >= fraction
  }
}
