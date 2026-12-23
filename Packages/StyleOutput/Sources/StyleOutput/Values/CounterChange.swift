/// One counter of a computed `counter-reset`, `counter-increment`, or
/// `counter-set` and its integer.
///
/// [CSS Lists 3, sections 4.1 and 4.2](https://drafts.csswg.org/css-lists-3/#counter-properties)
///
/// In JSON: `{ "name": "chapter", "value": 2 }`, with `"reversed": true`
/// for `reversed(chapter)`, and no `value` when a reversed reset leaves
/// it to be computed from the list.
public struct CounterChange: Sendable, Hashable {
  /// The counter's name, case-sensitive.
  public var name: String

  /// The integer: written, or the default when left out (0 for a reset or
  /// a set, 1 for an increment). Nil only for a reversed reset written
  /// without one, whose starting value comes from the list.
  public var value: Int?

  /// Whether `counter-reset` names it as `reversed(name)`.
  public var isReversed: Bool

  public init(name: String, value: Int?, isReversed: Bool = false) {
    self.name = name
    self.value = value
    self.isReversed = isReversed
  }
}

extension CounterChange: Codable {
  private enum CodingKeys: String, CodingKey {
    case name
    case reversed
    case value
  }

  /// Reads `{ "name": …, "value": … }`, `"reversed"` false when absent.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    name = try container.decode(String.self, forKey: .name)
    value = try container.decodeIfPresent(Int.self, forKey: .value)
    isReversed = try container.decodeIfPresent(Bool.self, forKey: .reversed) ?? false
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(name, forKey: .name)
    if isReversed { try container.encode(true, forKey: .reversed) }
    try container.encodeIfPresent(value, forKey: .value)
  }
}
