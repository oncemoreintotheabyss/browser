import StyleOutput

extension GridTrackList {
  /// The explicit tracks' sizes, an `auto-fill` or `auto-fit` repetition written out as many
  /// times as ``autoRepetitions(available:gap:)`` says.
  func explicitSizes(available: Double?, gap: Double) -> [GridTrackSize] {
    sizes(autoRepetitions: autoRepetitions(available: available, gap: gap))
  }

  /// How many times an `auto-fill` or `auto-fit` repetition repeats (CSS Grid Layout 2, section
  /// 7.2.3.2): in a definite space, the most that fit with the other tracks and the gaps, each
  /// track taken at its maximum sizing function when that is a length and at its minimum
  /// otherwise; at least once, and once in an indefinite space. `auto-fit` does not collapse
  /// its empty tracks yet.
  func autoRepetitions(available: Double?, gap: Double) -> Int {
    guard let repetition = autoRepetition, let available else { return 1 }
    let others = sizes(autoRepetitions: 0)
    let repeated = GridTrackList(components: repetition.components).sizes(autoRepetitions: 0)
    let otherLengths = others.map { Self.fixedLength(of: $0, available: available) }
    let repeatedLengths = repeated.map { Self.fixedLength(of: $0, available: available) }
    guard !repeated.isEmpty, otherLengths.allSatisfy({ $0 != nil }),
      repeatedLengths.allSatisfy({ $0 != nil })
    else { return 1 }
    let perRepetition =
      repeatedLengths.compactMap(\.self).reduce(0, +) + gap * Double(repeated.count)
    guard perRepetition > 0 else { return 1 }
    let fixed = otherLengths.compactMap(\.self).reduce(0, +) + gap * Double(others.count - 1)
    let fitting = ((available - fixed) / perRepetition + 1e-9).rounded(.down)
    let limit = Double(GridTrackList.maximumAutoTracks / repeated.count)
    return Int(max(1, min(fitting, limit)))
  }

  /// The most tracks an automatic repetition makes, so a tiny track cannot ask for millions.
  static let maximumAutoTracks = 10_000

  /// A `<fixed-size>`'s length: its maximum when that is a length, else its minimum.
  private static func fixedLength(of size: GridTrackSize, available: Double) -> Double? {
    switch size {
    case .breadth(.length(let length)): length.resolved(against: available)
    case .minmax(_, .length(let maximum)): maximum.resolved(against: available)
    case .minmax(.length(let minimum), _): minimum.resolved(against: available)
    default: nil
    }
  }
}
