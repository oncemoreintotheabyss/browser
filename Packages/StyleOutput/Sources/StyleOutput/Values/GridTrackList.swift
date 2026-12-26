/// A computed `grid-template-columns` or `grid-template-rows`: its line names, track sizes, and
/// `repeat()`s in the order they were written, empty for `none`.
///
/// [CSS Grid Layout 2, section 7.2](https://drafts.csswg.org/css-grid-2/#track-sizing)
///
/// In JSON: an array of ``GridTrackListComponent``s, so a list of sizes alone is an array of
/// sizes.
public struct GridTrackList: Sendable, Hashable {
  public var components: [GridTrackListComponent]

  public init(components: [GridTrackListComponent]) {
    self.components = components
  }

  /// `none`: no explicit tracks.
  public static let none = Self(components: [])

  /// The `repeat(auto-fill, …)` or `repeat(auto-fit, …)`, of which a list has at most one.
  public var autoRepetition: GridTrackRepetition? {
    for case .repetition(let repetition) in components where repetition.count.isAuto {
      return repetition
    }
    return nil
  }

  /// The explicit tracks' sizes, each `repeat()` written out, the automatic one
  /// `autoRepetitions` times.
  public func sizes(autoRepetitions: Int) -> [GridTrackSize] {
    components.flatMap { component -> [GridTrackSize] in
      switch component {
      case .lineNames: []
      case .size(let size): [size]
      case .repetition(let repetition):
        Array(
          repeating: repetition.sizes,
          count: repetition.count.times(autoRepetitions: autoRepetitions)
        ).flatMap(\.self)
      }
    }
  }

  /// The names of each explicit line, from the first to the last (one more than there are
  /// tracks), each `repeat()` written out as ``sizes(autoRepetitions:)`` does; names written
  /// side by side, such as the last of one repetition and the first of the next, are merged in
  /// order.
  public func lineNames(autoRepetitions: Int) -> [[String]] {
    var lines: [[String]] = [[]]
    for component in components {
      switch component {
      case .lineNames(let names): lines[lines.count - 1] += names
      case .size: lines.append([])
      case .repetition(let repetition):
        for _ in 0..<repetition.count.times(autoRepetitions: autoRepetitions) {
          for inner in repetition.components {
            if case .lineNames(let names) = inner {
              lines[lines.count - 1] += names
            } else {
              lines.append([])
            }
          }
        }
      }
    }
    return lines
  }
}

extension GridTrackRepetition.Count {
  /// Whether it is `auto-fill` or `auto-fit`.
  public var isAuto: Bool {
    if case .times = self { false } else { true }
  }

  func times(autoRepetitions: Int) -> Int {
    if case .times(let times) = self { times } else { autoRepetitions }
  }
}

extension GridTrackList: Codable {
  /// Reads an array of components.
  public init(from decoder: any Decoder) throws {
    components = try [GridTrackListComponent](from: decoder)
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    try components.encode(to: encoder)
  }
}
