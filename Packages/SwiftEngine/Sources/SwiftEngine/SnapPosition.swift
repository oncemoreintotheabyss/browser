import StyleOutput

/// A scroll position at which an element's snap area is aligned in the snapport.
///
/// https://drafts.csswg.org/css-scroll-snap-1/#scroll-snap-position
struct SnapPosition: Equatable, Sendable {
  let node: StyledNodeID

  /// The scroll position, limited to how far the page scrolls.
  let position: Double

  /// The scroll positions at which the snap area, when it is taller than the snapport, covers
  /// it.
  let covered: ClosedRange<Double>?

  /// `scroll-snap-stop: always`: a scroll does not pass it.
  let alwaysStops: Bool
}
