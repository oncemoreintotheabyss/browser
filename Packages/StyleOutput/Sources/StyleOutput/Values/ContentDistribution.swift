/// The computed value of `justify-content` and `align-content`: how a
/// container distributes the space its content leaves. One type for both;
/// Style accepts for each only the keywords its grammar has.
///
/// A keyword, with `safe` or `unsafe` before it (`overflow`) where it
/// takes one. In JSON, and in `cssText`, the value as `getComputedStyle()`
/// writes it: `"space-between"`, `"safe center"`, `"last baseline"`.
///
/// [CSS Box Alignment 3, section 5](https://drafts.csswg.org/css-align-3/#content-distribution)
public struct ContentDistribution: Sendable, Hashable {
  public var keyword: ContentDistributionKeyword
  public var overflow: OverflowAlignment?

  /// `normal`: the initial value.
  public static let normal = Self(.normal)

  public init(_ keyword: ContentDistributionKeyword, overflow: OverflowAlignment? = nil) {
    self.keyword = keyword
    self.overflow = overflow
  }

  /// The value written as `cssText` writes it; nil for anything else,
  /// such as `safe` before a keyword that takes none, or `flex-start`.
  public init?(cssText: String) {
    var words = cssText.split(separator: " ").map(String.init)
    let overflow = words.first.flatMap(OverflowAlignment.init(rawValue:))
    if overflow != nil { words.removeFirst() }
    guard let keyword = ContentDistributionKeyword(rawValue: words.joined(separator: " ")),
      overflow == nil || keyword.takesOverflowAlignment
    else { return nil }
    self.init(keyword, overflow: overflow)
  }

  /// The value as `getComputedStyle()` writes it.
  public var cssText: String {
    guard let overflow else { return keyword.rawValue }
    return "\(overflow.rawValue) \(keyword.rawValue)"
  }
}

extension ContentDistribution: Codable {
  /// Reads the form ``cssText`` writes.
  public init(from decoder: any Decoder) throws {
    let text = try decoder.singleValueContainer().decode(String.self)
    guard let distribution = Self(cssText: text) else {
      throw KeywordCoding.unknown(text, for: Self.self, in: decoder)
    }
    self = distribution
  }

  /// Writes ``cssText``.
  public func encode(to encoder: any Encoder) throws {
    try KeywordCoding.encode(keyword: cssText, to: encoder)
  }
}
