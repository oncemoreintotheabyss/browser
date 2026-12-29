/// The computed value of `offset-rotate`: how a box is turned as it moves
/// along its `offset-path`. "Computed value: computed `<angle>`, optionally
/// preceded by `auto`": `reverse` is `auto` and 180 degrees more. Nothing
/// moves boxes along a path yet.
///
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#offset-rotate-property)
///
/// In JSON: `{ "auto": true, "degrees": 30 }`, either member left out when
/// it is `false` or 0.
public struct OffsetRotate: Sendable, Hashable {
  /// Whether the box turns with the path's direction, `degrees` added.
  public var isAuto: Bool

  /// The angle in degrees: added to the path's direction when `isAuto`,
  /// the whole rotation otherwise.
  public var degrees: Double

  /// `auto`: the initial value.
  public static let auto = Self(isAuto: true, degrees: 0)

  public init(isAuto: Bool, degrees: Double) {
    self.isAuto = isAuto
    self.degrees = degrees
  }
}

extension OffsetRotate: Codable {
  private enum CodingKeys: String, CodingKey {
    case isAuto = "auto"
    case degrees
  }

  /// Reads `{ "auto": …, "degrees": … }`, a member left out being `false` or 0.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      isAuto: try container.decodeIfPresent(Bool.self, forKey: .isAuto) ?? false,
      degrees: try container.decodeIfPresent(Double.self, forKey: .degrees) ?? 0)
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    if isAuto { try container.encode(true, forKey: .isAuto) }
    if degrees != 0 { try container.encode(degrees, forKey: .degrees) }
  }
}
