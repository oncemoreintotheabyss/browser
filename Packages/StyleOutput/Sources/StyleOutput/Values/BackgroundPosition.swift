/// One layer's computed `background-position`: where the image's top-left
/// corner goes in the positioning area.
///
/// [CSS Backgrounds 3, section 2.6](https://drafts.csswg.org/css-backgrounds-3/#background-position):
/// computed as "a pair of offsets (horizontal and vertical), each given as
/// a computed `<length-percentage>` value, representing the distance of
/// the left edge and top edge (respectively) of the background image from
/// the left and top edges (respectively) of the background positioning
/// area". A percentage `p` puts the point `p` of the way across the image
/// at `p` of the way across the area, so Paint resolves it against the
/// area's size less the image's. Keywords and edge offsets are already
/// percentages and sums (`right 10px` is `calc(100% - 10px)`).
///
/// In JSON: `[horizontal, vertical]`, each a `<length-percentage>`.
public struct BackgroundPosition: Sendable, Hashable {
  public var horizontal: LengthPercentage
  public var vertical: LengthPercentage

  /// `0% 0%`: the initial value.
  public static let topLeft = Self(
    horizontal: .percentage(percent: 0), vertical: .percentage(percent: 0))

  /// `50% 50%`: the initial value of `object-position`, which is a
  /// position of the same kind.
  public static let center = Self(
    horizontal: .percentage(percent: 50), vertical: .percentage(percent: 50))

  public init(horizontal: LengthPercentage, vertical: LengthPercentage) {
    self.horizontal = horizontal
    self.vertical = vertical
  }
}

extension BackgroundPosition: Codable {
  public init(from decoder: any Decoder) throws {
    let pair = try PairCoding.decode(LengthPercentage.self, from: decoder)
    self.init(horizontal: pair.first, vertical: pair.second)
  }

  public func encode(to encoder: any Encoder) throws {
    try PairCoding.encode(horizontal, vertical, to: encoder)
  }
}
