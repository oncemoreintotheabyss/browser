/// One layer's computed `background-image`.
///
/// [CSS Backgrounds 3, section 2.3](https://drafts.csswg.org/css-backgrounds-3/#background-image):
/// `<image> | none`. Only URLs are images so far; gradients (CSS Images 3)
/// will be a case of their own.
///
/// In JSON: `"none"`, or an ``ImageReference`` object.
public enum BackgroundImage: Sendable, Hashable {
  case none
  case url(ImageReference)
}

extension BackgroundImage: Codable {
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    self = .url(try ImageReference(from: decoder))
  }

  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .none: try KeywordCoding.encode(keyword: "none", to: encoder)
    case .url(let reference): try reference.encode(to: encoder)
    }
  }
}
