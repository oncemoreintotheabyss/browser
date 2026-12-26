/// The computed value of `align-items`, `align-self`, `justify-items`, and
/// `justify-self`: where an item goes on its container's axis. `auto` is
/// only the `-self` properties'; it takes the parent's `-items`. `left`,
/// `right`, and `legacy` are only the `justify-` properties'.
///
/// A keyword, with `safe` or `unsafe` before it (`overflow`) where it
/// takes one, or with `legacy` (`isLegacy`, `justify-items` only, with
/// `left`, `right`, or `center`): `legacy` alone computes to the parent's
/// legacy value, or to `normal`, so it is never on its own here.
///
/// In JSON, and in `cssText`, the value as `getComputedStyle()` writes it:
/// `"center"`, `"safe flow-end"`, `"legacy left"`, `"last baseline"`.
///
/// [CSS Box Alignment 3, section 6](https://drafts.csswg.org/css-align-3/#self-alignment)
public struct ItemAlignment: Sendable, Hashable {
  public var keyword: ItemAlignmentKeyword
  public var overflow: OverflowAlignment?
  public var isLegacy: Bool

  /// `auto`: the initial value of `align-self` and `justify-self`.
  public static let auto = Self(.auto)

  /// `normal`: the initial value of `align-items` and `justify-items`.
  public static let normal = Self(.normal)

  public init(_ keyword: ItemAlignmentKeyword, overflow: OverflowAlignment? = nil) {
    self.keyword = keyword
    self.overflow = overflow
    self.isLegacy = false
  }

  /// `legacy` with `left`, `right`, or `center`; nil with another keyword.
  public static func legacy(_ keyword: ItemAlignmentKeyword) -> Self? {
    guard keyword.takesLegacy else { return nil }
    var alignment = Self(keyword)
    alignment.isLegacy = true
    return alignment
  }

  /// The value written as `cssText` writes it; nil for anything else,
  /// such as `safe` before a keyword that takes none, or `flex-start`.
  public init?(cssText: String) {
    var words = cssText.split(separator: " ").map(String.init)
    if words.first == "legacy", words.count == 2,
      let keyword = ItemAlignmentKeyword(rawValue: words[1]), let legacy = Self.legacy(keyword)
    {
      self = legacy
      return
    }
    let overflow = words.first.flatMap(OverflowAlignment.init(rawValue:))
    if overflow != nil { words.removeFirst() }
    guard let keyword = ItemAlignmentKeyword(rawValue: words.joined(separator: " ")),
      overflow == nil || keyword.takesOverflowAlignment
    else { return nil }
    self.init(keyword, overflow: overflow)
  }

  /// The value as `getComputedStyle()` writes it.
  public var cssText: String {
    if isLegacy { return "legacy \(keyword.rawValue)" }
    guard let overflow else { return keyword.rawValue }
    return "\(overflow.rawValue) \(keyword.rawValue)"
  }
}

extension ItemAlignment: Codable {
  /// Reads the form ``cssText`` writes.
  public init(from decoder: any Decoder) throws {
    let text = try decoder.singleValueContainer().decode(String.self)
    guard let alignment = Self(cssText: text) else {
      throw KeywordCoding.unknown(text, for: Self.self, in: decoder)
    }
    self = alignment
  }

  /// Writes ``cssText``.
  public func encode(to encoder: any Encoder) throws {
    try KeywordCoding.encode(keyword: cssText, to: encoder)
  }
}
