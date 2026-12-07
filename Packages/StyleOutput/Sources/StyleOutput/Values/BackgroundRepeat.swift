/// One layer's computed `background-repeat`: how the image repeats along
/// each axis.
///
/// [CSS Backgrounds 3, section 2.4](https://drafts.csswg.org/css-backgrounds-3/#background-repeat):
/// `repeat-x` computes to `repeat no-repeat`, `repeat-y` to `no-repeat
/// repeat`, and one keyword to itself twice.
///
/// In JSON: `["repeat", "no-repeat"]`, horizontal then vertical.
public struct BackgroundRepeat: Sendable, Hashable {
  /// How an image repeats along one axis.
  public enum Style: String, Sendable, Hashable, Codable, CaseIterable {
    case noRepeat = "no-repeat"
    case `repeat`
    case round
    case space
  }

  public var horizontal: Style
  public var vertical: Style

  /// `repeat`: the initial value.
  public static let `repeat` = Self(horizontal: .repeat, vertical: .repeat)

  public init(horizontal: Style, vertical: Style) {
    self.horizontal = horizontal
    self.vertical = vertical
  }
}

extension BackgroundRepeat: Codable {
  public init(from decoder: any Decoder) throws {
    let pair = try PairCoding.decode(Style.self, from: decoder)
    self.init(horizontal: pair.first, vertical: pair.second)
  }

  public func encode(to encoder: any Encoder) throws {
    try PairCoding.encode(horizontal, vertical, to: encoder)
  }
}
