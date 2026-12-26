/// One axis's sized tracks and the gap between them: where each track starts and how much
/// room a run of them takes.
struct GridTracks {
  let sizes: [Double]
  let gap: Double

  /// Where the first of `tracks` starts, from the start of the first track.
  func start(of tracks: Range<Int>) -> Double {
    sizes.prefix(tracks.lowerBound).reduce(0, +) + gap * Double(tracks.lowerBound)
  }

  /// The size of `tracks` and the gaps between them.
  func size(of tracks: Range<Int>) -> Double {
    let spanned = tracks.clamped(to: 0..<sizes.count)
    return spanned.reduce(0.0) { $0 + sizes[$1] } + gap * Double(max(0, spanned.count - 1))
  }

  /// The size of all the tracks and the gaps between them.
  var total: Double { size(of: 0..<sizes.count) }
}
