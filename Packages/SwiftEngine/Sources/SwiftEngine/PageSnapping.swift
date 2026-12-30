/// Where the page comes to rest when it is scrolled, from its scroll snap positions: a pure
/// calculation in page units, along the page's vertical axis.
///
/// CSS leaves the choice of a position to the user agent within some rules, so what is not a
/// rule is a choice recorded in this package's decisions.
///
/// https://drafts.csswg.org/css-scroll-snap-1/#snap-mechanics
struct PageSnapping: Equatable, Sendable {
  /// What a scroll was meant to do, which decides the positions it may snap to.
  enum Intent: Equatable, Sendable {
    /// Goes to a place whatever was shown before: Home and End, a fragment.
    case absolute
    /// Moves a page's height one way.
    case page
    /// Moves a little one way: an arrow key.
    case step
    /// Moves one way and ends somewhere: a drag or a fling.
    case swipe
  }

  /// `mandatory`: the page always rests at a snap position when it has one. Otherwise only when
  /// it would have come to rest near one.
  let isMandatory: Bool

  /// The snap positions, limited to how far the page scrolls, from the top down.
  let positions: [SnapPosition]

  /// The height of the snapport: the viewport less the root's `scroll-padding`.
  let snapportHeight: Double

  /// Where the page may rest: at each snap position, and anywhere that a snap area taller than
  /// the snapport covers it with no other position near.
  let rests: [ClosedRange<Double>]

  /// The least two scroll positions differ by; the view may round them to the display's pixels.
  private static let tolerance = 1.0

  /// Nil when there is nothing to snap to.
  init?(isMandatory: Bool, positions: [SnapPosition], snapportHeight: Double) {
    guard !positions.isEmpty else { return nil }
    self.isMandatory = isMandatory
    self.positions = positions.sorted { $0.position < $1.position }
    self.snapportHeight = snapportHeight
    rests =
      self.positions.map { $0.position...$0.position }
      + Self.coveredRanges(self.positions, snapportHeight: snapportHeight)
  }

  /// How near a snap position a scroll must end to be drawn to it, when it may also rest
  /// elsewhere; and how far a scroll must go to leave the position it started at.
  private var pull: Double { snapportHeight / 3 }

  /// The parts of the tall snap areas the page scrolls freely in: where one covers the snapport
  /// and the snap positions before and after are further apart than the snapport is high.
  ///
  /// https://drafts.csswg.org/css-scroll-snap-1/#snap-overflow
  private static func coveredRanges(
    _ positions: [SnapPosition], snapportHeight: Double
  ) -> [ClosedRange<Double>] {
    let edges = [-.infinity] + positions.map(\.position) + [.infinity]
    let gaps = zip(edges, edges.dropFirst()).filter { $1 - $0 > snapportHeight }
    return positions.compactMap(\.covered).flatMap { covered in
      gaps.compactMap { above, below in
        covered.overlaps(above...below) ? covered.clamped(to: above...below) : nil
      }
    }
  }

  /// Where a scroll from `start` that would end at `end` comes to rest.
  func rest(from start: Double, to end: Double, intent: Intent) -> Double {
    guard intent != .absolute, abs(end - start) >= Self.tolerance else {
      return isMandatory ? nearest(to: end, in: rests) ?? end : end
    }
    if let stop = compulsoryStop(from: start, to: end) { return stop }

    let candidates = ahead(from: start, to: end, intent: intent)
    if isMandatory { return nearest(to: end, in: candidates) ?? nearest(to: end, in: rests) ?? end }
    guard let nearest = nearest(to: end, in: candidates), abs(nearest - end) <= pull else {
      return end
    }
    return nearest
  }

  /// The first position with `scroll-snap-stop: always` on the way, which no scroll may pass.
  ///
  /// https://drafts.csswg.org/css-scroll-snap-1/#scroll-snap-stop
  private func compulsoryStop(from start: Double, to end: Double) -> Double? {
    let passed = positions.filter { snap in
      snap.alwaysStops && abs(snap.position - start) >= Self.tolerance
        && (min(start, end)...max(start, end)).contains(snap.position)
    }
    return passed.map(\.position).min { abs($0 - start) < abs($1 - start) }
  }

  /// The rests in the direction of a scroll. Where it started counts only for a swipe that went
  /// no further than `pull`, so that a reader can always leave a snap position. A page's scroll
  /// takes one no more than a snapport away before any further.
  private func ahead(
    from start: Double, to end: Double, intent: Intent
  ) -> [ClosedRange<Double>] {
    let mayStay = intent == .swipe && abs(end - start) <= pull
    let least = mayStay ? 0 : Self.tolerance
    let isDown = end > start
    let reach = { (distance: Double) in
      isDown ? (start + least)...(start + distance) : (start - distance)...(start - least)
    }
    let all = clip(rests, to: reach(.infinity))
    guard intent == .page else { return all }
    let near = clip(rests, to: reach(max(snapportHeight, least)))
    return near.isEmpty ? all : near
  }

  private func clip(
    _ ranges: [ClosedRange<Double>], to limits: ClosedRange<Double>
  ) -> [ClosedRange<Double>] {
    ranges.compactMap { $0.overlaps(limits) ? $0.clamped(to: limits) : nil }
  }

  private func nearest(to position: Double, in ranges: [ClosedRange<Double>]) -> Double? {
    ranges.map { min(max(position, $0.lowerBound), $0.upperBound) }
      .min { abs($0 - position) < abs($1 - position) }
  }

  /// The snap positions the page is at when it is scrolled to `position`.
  func positions(at position: Double) -> [SnapPosition] {
    positions.filter { abs($0.position - position) < Self.tolerance }
  }
}
