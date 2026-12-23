/// A computed easing function, as specified: the keywords stay keywords,
/// but `step-start` and `step-end`, which compute to `steps(1, start)` and
/// `steps(1, end)`. `linear()` with stops is not covered yet.
///
/// [CSS Easing 2, section 2](https://drafts.csswg.org/css-easing-2/#easing-functions)
///
/// In JSON: the keyword, `{ "cubic-bezier": [x1, y1, x2, y2] }`, or
/// `{ "steps": 4, "position": "jump-end" }`.
public enum EasingFunction: Sendable, Hashable {
  case ease
  case easeIn
  case easeInOut
  case easeOut
  case linear

  /// `cubic-bezier(x1, y1, x2, y2)`: the x values are in [0, 1].
  case cubicBezier([Double])

  /// `steps(count, position)`: at least one step, two for `jump-none`.
  case steps(Int, StepPosition)

  /// The keyword's CSS name, for the keyword cases.
  public var keyword: String? {
    switch self {
    case .ease: "ease"
    case .easeIn: "ease-in"
    case .easeInOut: "ease-in-out"
    case .easeOut: "ease-out"
    case .linear: "linear"
    case .cubicBezier, .steps: nil
    }
  }

  /// The keyword case named `keyword`, or nil.
  public init?(keyword: String) {
    let keywords: [Self] = [.ease, .easeIn, .easeInOut, .easeOut, .linear]
    guard let match = keywords.first(where: { $0.keyword == keyword }) else { return nil }
    self = match
  }
}

extension EasingFunction: Codable {
  private enum CodingKeys: String, CodingKey {
    case cubicBezier = "cubic-bezier"
    case position
    case steps
  }

  /// Reads the forms the type's documentation lists.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard let function = Self(keyword: keyword) else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = function
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if let points = try container.decodeIfPresent([Double].self, forKey: .cubicBezier) {
      self = .cubicBezier(points)
      return
    }
    self = .steps(
      try container.decode(Int.self, forKey: .steps),
      try container.decode(StepPosition.self, forKey: .position))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .cubicBezier(let points):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(points, forKey: .cubicBezier)
    case .steps(let count, let position):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(count, forKey: .steps)
      try container.encode(position, forKey: .position)
    default:
      try KeywordCoding.encode(keyword: keyword ?? "", to: encoder)
    }
  }
}
