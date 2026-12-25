/// The computed value of `font-variant-numeric`: which glyphs to use for numbers, fractions,
/// and ordinals. Typesetting does not apply it yet.
///
/// [CSS Fonts 4, `font-variant-numeric`](https://drafts.csswg.org/css-fonts-4/#font-variant-numeric-prop):
/// `normal | [ <numeric-figure-values> || <numeric-spacing-values> ||
/// <numeric-fraction-values> || ordinal || slashed-zero ]`.
///
/// In JSON: `"normal"`, or a list of the keywords that apply, each once, in the order the
/// grammar lists them: `["oldstyle-nums", "ordinal"]`.
public struct FontVariantNumeric: Sendable, Hashable {
  /// `<numeric-figure-values>`.
  public enum Figure: String, Sendable, Hashable, CaseIterable {
    case liningNums = "lining-nums"
    case oldstyleNums = "oldstyle-nums"
  }

  /// `<numeric-spacing-values>`.
  public enum Spacing: String, Sendable, Hashable, CaseIterable {
    case proportionalNums = "proportional-nums"
    case tabularNums = "tabular-nums"
  }

  /// `<numeric-fraction-values>`.
  public enum Fraction: String, Sendable, Hashable, CaseIterable {
    case diagonalFractions = "diagonal-fractions"
    case stackedFractions = "stacked-fractions"
  }

  public var figure: Figure?
  public var spacing: Spacing?
  public var fraction: Fraction?
  public var ordinal: Bool
  public var slashedZero: Bool

  /// The initial value: no numeric glyphs asked for.
  public static let normal = Self()

  public init(
    figure: Figure? = nil, spacing: Spacing? = nil, fraction: Fraction? = nil,
    ordinal: Bool = false, slashedZero: Bool = false
  ) {
    self.figure = figure
    self.spacing = spacing
    self.fraction = fraction
    self.ordinal = ordinal
    self.slashedZero = slashedZero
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
    [
      figure?.rawValue, spacing?.rawValue, fraction?.rawValue,
      ordinal ? "ordinal" : nil, slashedZero ? "slashed-zero" : nil,
    ].compactMap(\.self)
  }

  private mutating func add(_ keyword: String) -> Bool {
    if let value = Figure(rawValue: keyword), figure == nil {
      figure = value
    } else if let value = Spacing(rawValue: keyword), spacing == nil {
      spacing = value
    } else if let value = Fraction(rawValue: keyword), fraction == nil {
      fraction = value
    } else if keyword == "ordinal", !ordinal {
      ordinal = true
    } else if keyword == "slashed-zero", !slashedZero {
      slashedZero = true
    } else {
      return false
    }
    return true
  }
}

extension FontVariantNumeric: Codable {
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
