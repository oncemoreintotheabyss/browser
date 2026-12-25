/// The computed value of `font-variant-east-asian`: which East Asian glyph forms to use.
/// Typesetting does not apply it yet.
///
/// [CSS Fonts 4, `font-variant-east-asian`](https://drafts.csswg.org/css-fonts-4/#font-variant-east-asian-prop):
/// `normal | [ <east-asian-variant-values> || <east-asian-width-values> || ruby ]`.
///
/// In JSON: `"normal"`, or a list of the keywords that apply, each once, in the order the
/// grammar lists them: `["jis04", "proportional-width"]`.
public struct FontVariantEastAsian: Sendable, Hashable {
  /// `<east-asian-variant-values>`.
  public enum Variant: String, Sendable, Hashable, CaseIterable {
    case jis78, jis83, jis90, jis04, simplified, traditional
  }

  /// `<east-asian-width-values>`.
  public enum Width: String, Sendable, Hashable, CaseIterable {
    case fullWidth = "full-width"
    case proportionalWidth = "proportional-width"
  }

  public var variant: Variant?
  public var width: Width?
  public var ruby: Bool

  /// The initial value: no East Asian forms asked for.
  public static let normal = Self()

  public init(variant: Variant? = nil, width: Width? = nil, ruby: Bool = false) {
    self.variant = variant
    self.width = width
    self.ruby = ruby
  }

  /// The value the keywords name in any order, or nil when one is unknown or two fill the
  /// same slot. An empty list is `normal`.
  public init?(keywords: [String]) {
    self.init()
    for keyword in keywords {
      guard add(keyword) else { return nil }
    }
  }

  /// The keywords that apply, in the order the grammar lists them; empty for `normal`.
  public var keywords: [String] {
    [variant?.rawValue, width?.rawValue, ruby ? "ruby" : nil].compactMap(\.self)
  }

  private mutating func add(_ keyword: String) -> Bool {
    if let value = Variant(rawValue: keyword), variant == nil {
      variant = value
    } else if let value = Width(rawValue: keyword), width == nil {
      width = value
    } else if keyword == "ruby", !ruby {
      ruby = true
    } else {
      return false
    }
    return true
  }
}

extension FontVariantEastAsian: Codable {
  /// Reads `"normal"` or a non-empty list of keywords.
  public init(from decoder: any Decoder) throws {
    let keywords = try FontVariantKeywords.decode(from: decoder, for: Self.self)
    guard let value = Self(keywords: keywords) else {
      throw FontVariantKeywords.invalid(keywords, for: Self.self, in: decoder)
    }
    self = value
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    try FontVariantKeywords.encode(keywords, to: encoder)
  }
}
