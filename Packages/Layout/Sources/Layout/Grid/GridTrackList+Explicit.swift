import StyleOutput

extension GridTrackList {
  /// How many times an `auto-fill` or `auto-fit` repetition repeats (CSS Grid Layout 2, section
  /// 7.2.3.2): in a definite size or maximum size (`available`), the most that fit with the
  /// other tracks and the gaps, each track taken at its maximum sizing function when that is a
  /// length and at its minimum otherwise; else, with a definite minimum size, the fewest that
  /// reach it; at least once, and once with neither.
  ///
  /// "If the grid container has a definite size or max size in the relevant axis, then the
  /// number of repetitions is the largest possible positive integer that does not cause the
  /// grid to overflow the content box of its grid container … Otherwise, if the grid container
  /// has a definite min size in the relevant axis, the number of repetitions is the smallest
  /// possible positive integer that fulfills that minimum requirement. Otherwise, the specified
  /// track list repeats only once."
  func autoRepetitions(available: Double?, minimum: Double? = nil, gap: Double) -> Int {
    guard let repetition = autoRepetition, let space = available ?? minimum else { return 1 }
    let others = sizes(autoRepetitions: 0)
    let repeated = GridTrackList(components: repetition.components).sizes(autoRepetitions: 0)
    let otherLengths = others.map { Self.fixedLength(of: $0, available: space) }
    let repeatedLengths = repeated.map { Self.fixedLength(of: $0, available: space) }
    guard !repeated.isEmpty, otherLengths.allSatisfy({ $0 != nil }),
      repeatedLengths.allSatisfy({ $0 != nil })
    else { return 1 }
    let perRepetition =
      repeatedLengths.compactMap(\.self).reduce(0, +) + gap * Double(repeated.count)
    guard perRepetition > 0 else { return 1 }
    let fixed = otherLengths.compactMap(\.self).reduce(0, +) + gap * Double(others.count - 1)
    let exact = (space - fixed) / perRepetition
    let fitting = available == nil ? (exact - 1e-9).rounded(.up) : (exact + 1e-9).rounded(.down)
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
