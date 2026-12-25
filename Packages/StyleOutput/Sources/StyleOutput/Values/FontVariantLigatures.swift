/// The computed value of `font-variant-ligatures`: which kinds of ligatures and contextual
/// forms are turned on or off. Typesetting does not apply it yet.
///
/// [CSS Fonts 4, `font-variant-ligatures`](https://drafts.csswg.org/css-fonts-4/#font-variant-ligatures-prop):
/// `normal | none | [ <common-lig-values> || <discretionary-lig-values> ||
/// <historical-lig-values> || <contextual-alt-values> ]`.
///
/// Each kind is `true` when turned on (`common-ligatures`), `false` when turned off
/// (`no-common-ligatures`), and nil when left to the font.
///
/// In JSON: `"normal"`, `"none"`, or a list of the keywords that apply, one per kind, in the
/// order the grammar lists them: `["common-ligatures", "no-contextual"]`.
public struct FontVariantLigatures: Sendable, Hashable {
  public var common: Bool?
  public var discretionary: Bool?
  public var historical: Bool?
  public var contextual: Bool?
  /// Whether the value is `none`, which turns every kind off.
  public var isNone: Bool

  /// The initial value: every kind left to the font.
  public static let normal = Self()

  /// `none`: every kind turned off.
  public static let none = Self(isNone: true)

  public init(
    common: Bool? = nil, discretionary: Bool? = nil, historical: Bool? = nil,
    contextual: Bool? = nil, isNone: Bool = false
  ) {
    self.common = common
    self.discretionary = discretionary
    self.historical = historical
    self.contextual = contextual
    self.isNone = isNone
  }

  /// The value the keywords name in any order, or nil when one is unknown or two name the
  /// same kind. An empty list is `normal`; `none` stands alone.
  public init?(keywords: [String]) {
    if keywords == ["none"] {
      self = .none
      return
    }
    self.init()
    for keyword in keywords {
      guard add(keyword) else { return nil }
    }
  }

  /// The keywords that apply, in the order the grammar lists them; empty for `normal`.
  public var keywords: [String] {
    if isNone { return ["none"] }
    return [
      Self.keyword(common, "common-ligatures"),
      Self.keyword(discretionary, "discretionary-ligatures"),
      Self.keyword(historical, "historical-ligatures"),
      Self.keyword(contextual, "contextual"),
    ].compactMap(\.self)
  }

  private static func keyword(_ isOn: Bool?, _ name: String) -> String? {
    isOn.map { $0 ? name : "no-\(name)" }
  }

  private mutating func add(_ keyword: String) -> Bool {
    let isOn = !keyword.hasPrefix("no-")
    let name = isOn ? keyword : String(keyword.dropFirst(3))
    switch name {
    case "common-ligatures" where common == nil: common = isOn
    case "discretionary-ligatures" where discretionary == nil: discretionary = isOn
    case "historical-ligatures" where historical == nil: historical = isOn
    case "contextual" where contextual == nil: contextual = isOn
    default: return false
    }
    return true
  }
}

extension FontVariantLigatures: Codable {
  /// Reads `"normal"`, `"none"`, or a non-empty list of keywords.
  public init(from decoder: any Decoder) throws {
    if KeywordCoding.keyword(from: decoder) == "none" {
      self = .none
      return
    }
    let keywords = try FontVariantKeywords.decode(from: decoder, for: Self.self)
    guard let value = Self(keywords: keywords), !value.isNone else {
      throw FontVariantKeywords.invalid(keywords, for: Self.self, in: decoder)
    }
    self = value
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if isNone {
      return try KeywordCoding.encode(keyword: "none", to: encoder)
    }
    try FontVariantKeywords.encode(keywords, to: encoder)
  }
}
