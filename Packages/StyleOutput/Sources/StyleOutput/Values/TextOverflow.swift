/// The computed value of `text-overflow`: what a block container that clips
/// its overflow shows at the edge of a line whose content overflows it.
///
/// [CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow)
///
/// `fade` is not here: Style does not accept it.
///
/// In JSON a mark alone (`"ellipsis"`) for the line's end edge, or a list of
/// the left edge's mark and the right edge's (`["clip", "ellipsis"]`).
public enum TextOverflow: Sendable, Hashable {
  /// One value: the line's end edge. The start edge clips.
  case end(Mark)

  /// Two values: "the first value applies to the line-left edge, and the
  /// second value applies to the line-right edge".
  case sides(left: Mark, right: Mark)

  /// What an edge shows. In JSON `"clip"`, `"ellipsis"`, or
  /// `{ "string": "-" }`.
  public enum Mark: Sendable, Hashable {
    /// Nothing: the content is cut at the edge.
    case clip

    /// An ellipsis.
    case ellipsis

    /// The string given.
    case string(String)
  }

  /// `clip`: the initial value.
  public static let clip = Self.end(.clip)

  /// The left and the right edge's marks in a line of this direction.
  public func marks(in direction: Direction) -> (left: Mark, right: Mark) {
    switch self {
    case .end(let mark): direction == .leftToRight ? (.clip, mark) : (mark, .clip)
    case .sides(let left, let right): (left, right)
    }
  }
}

extension TextOverflow: Codable {
  /// Reads a mark or a list of two.
  public init(from decoder: any Decoder) throws {
    guard var container = try? decoder.unkeyedContainer() else {
      self = .end(try Mark(from: decoder))
      return
    }
    self = .sides(
      left: try container.decode(Mark.self), right: try container.decode(Mark.self))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .end(let mark):
      try mark.encode(to: encoder)
    case .sides(let left, let right):
      var container = encoder.unkeyedContainer()
      try container.encode(left)
      try container.encode(right)
    }
  }
}

extension TextOverflow.Mark: Codable {
  private enum CodingKeys: String, CodingKey {
    case string
  }

  /// Reads `"clip"`, `"ellipsis"`, or `{ "string": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .string(try container.decode(String.self, forKey: .string))
      return
    }
    switch keyword {
    case "clip": self = .clip
    case "ellipsis": self = .ellipsis
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .clip: try KeywordCoding.encode(keyword: "clip", to: encoder)
    case .ellipsis: try KeywordCoding.encode(keyword: "ellipsis", to: encoder)
    case .string(let string):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(string, forKey: .string)
    }
  }
}
