/// A `repeat()` in a ``GridTrackList``: its tracks and line names, repeated a number of times
/// or, for `auto-fill` and `auto-fit`, as many times as fit, which layout works out.
///
/// [CSS Grid Layout 2, section 7.2.3](https://drafts.csswg.org/css-grid-2/#repeat-notation)
///
/// In JSON: `{ "repeat": 2, "tracks": [...] }`, `"repeat"` being an integer, `"auto-fill"`, or
/// `"auto-fit"`, and `"tracks"` line names and sizes as ``GridTrackListComponent`` writes them.
public struct GridTrackRepetition: Sendable, Hashable {
  public var count: Count
  /// The line names and sizes repeated, never a repetition.
  public var components: [GridTrackListComponent]

  public init(count: Count, components: [GridTrackListComponent]) {
    self.count = count
    self.components = components
  }

  /// How many times the tracks repeat.
  public enum Count: Sendable, Hashable {
    /// `repeat(<integer>, …)`.
    case times(Int)
    /// `repeat(auto-fill, …)`: as many as fit.
    case autoFill
    /// `repeat(auto-fit, …)`: as many as fit, empty ones collapsed.
    case autoFit
  }

  /// The sizes, once through.
  var sizes: [GridTrackSize] {
    components.compactMap { component in
      if case .size(let size) = component { size } else { nil }
    }
  }
}

extension GridTrackRepetition: Codable {
  private enum CodingKeys: String, CodingKey {
    case count = "repeat"
    case tracks
  }

  /// Reads `{ "repeat": …, "tracks": … }`.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    components = try container.decode([GridTrackListComponent].self, forKey: .tracks)
    if let times = try? container.decode(Int.self, forKey: .count) {
      count = .times(times)
      return
    }
    switch try container.decode(String.self, forKey: .count) {
    case "auto-fill": count = .autoFill
    case "auto-fit": count = .autoFit
    case let keyword:
      throw DecodingError.dataCorruptedError(
        forKey: .count, in: container,
        debugDescription: "\"\(keyword)\" is not a repetition count")
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch count {
    case .times(let times): try container.encode(times, forKey: .count)
    case .autoFill: try container.encode("auto-fill", forKey: .count)
    case .autoFit: try container.encode("auto-fit", forKey: .count)
    }
    try container.encode(components, forKey: .tracks)
  }
}
