/// One part of a ``GridTrackList``, in the order it was written: a set of line names, a track
/// size, or a `repeat()`.
///
/// In JSON: a size as ``GridTrackSize`` writes it, `{ "names": ["a", "b"] }`, or a repetition
/// as ``GridTrackRepetition`` writes it.
public enum GridTrackListComponent: Sendable, Hashable {
  /// `[a b]`: the names of the line between the tracks on either side, never empty.
  case lineNames([String])
  case size(GridTrackSize)
  /// `repeat()`, whose own components are line names and sizes only.
  case repetition(GridTrackRepetition)
}

extension GridTrackListComponent: Codable {
  private enum CodingKeys: String, CodingKey {
    case names
    case repeatCount = "repeat"
  }

  /// Reads `{ "names": … }`, `{ "repeat": …, "tracks": … }`, or a size.
  public init(from decoder: any Decoder) throws {
    if let container = try? decoder.container(keyedBy: CodingKeys.self) {
      if let names = try container.decodeIfPresent([String].self, forKey: .names) {
        self = .lineNames(names)
        return
      }
      if container.contains(.repeatCount) {
        self = .repetition(try GridTrackRepetition(from: decoder))
        return
      }
    }
    self = .size(try GridTrackSize(from: decoder))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .lineNames(let names):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(names, forKey: .names)
    case .size(let size): try size.encode(to: encoder)
    case .repetition(let repetition): try repetition.encode(to: encoder)
    }
  }
}
