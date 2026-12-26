/// One axis's sized tracks and the gap between them: where each track starts and how much
/// room a run of them takes.
///
/// A collapsed track (an empty `auto-fit` one) is 0 wide, and "the gutters on either side of it
/// … collapse" (CSS Grid Layout 2, section 7.2.3.2): a gap is only between tracks that are not.
struct GridTracks {
  let sizes: [Double]
  let gap: Double
  var collapsed: Set<Int> = []

  /// Where the first of `tracks` starts, from the start of the first track.
  func start(of tracks: Range<Int>) -> Double {
    sizes.prefix(tracks.lowerBound).reduce(0, +) + gap * Double(gutters(before: tracks.lowerBound))
  }

  /// The size of `tracks` and the gaps between them.
  func size(of tracks: Range<Int>) -> Double {
    let spanned = tracks.clamped(to: 0..<sizes.count)
    let open = spanned.count { !collapsed.contains($0) }
    return spanned.reduce(0.0) { $0 + sizes[$1] } + gap * Double(max(0, open - 1))
  }

  /// The size of all the tracks and the gaps between them.
  var total: Double { size(of: 0..<sizes.count) }

  /// The gaps before track `index`: one after each track before it that is not collapsed.
  private func gutters(before index: Int) -> Int {
    (0..<min(index, sizes.count)).count { !collapsed.contains($0) } + max(0, index - sizes.count)
  }
}
