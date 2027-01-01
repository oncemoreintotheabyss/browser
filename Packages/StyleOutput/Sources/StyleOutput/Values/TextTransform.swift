/// The computed value of `text-transform`: how the text shown differs from the text in the
/// document.
///
/// [CSS Text 4, `text-transform`](https://drafts.csswg.org/css-text-4/#text-transform-property):
/// `none | [ [ capitalize | uppercase | lowercase ] || full-width || full-size-kana ] | math-auto`.
///
/// In JSON: `"none"`, or a list of the keywords that apply, each once, in the order the
/// grammar lists them: `["uppercase", "full-width"]`.
public struct TextTransform: Sendable, Hashable {
  /// Which letters change case.
  public enum LetterCase: String, Sendable, Hashable, CaseIterable {
    /// The first letter of each word is put in titlecase, the others stay as they are.
    case capitalize
    case lowercase
    case uppercase
  }

  public var letterCase: LetterCase?

  /// Characters take their full-width form, where they have one.
  public var isFullWidth: Bool

  /// Small kana become full-size kana.
  public var isFullSizeKana: Bool

  /// A single character becomes its italic mathematical form, as MathML's `mi` asks for.
  /// It stands alone: the other members are then unset.
  public private(set) var isMathAuto = false

  /// The initial value: text is shown as it is.
  public static let none = Self()

  /// `math-auto`.
  public static let mathAuto: Self = {
    var transform = Self()
    transform.isMathAuto = true
    return transform
  }()

  public init(
    letterCase: LetterCase? = nil, isFullWidth: Bool = false, isFullSizeKana: Bool = false
  ) {
    self.letterCase = letterCase
    self.isFullWidth = isFullWidth
    self.isFullSizeKana = isFullSizeKana
  }

  /// The value the keywords name in any order, or nil when one is unknown, one is repeated, or
  /// two cannot go together. An empty list is `none`.
  public init?(keywords: [String]) {
    self.init()
    if keywords == ["math-auto"] {
      self = .mathAuto
      return
    }
    for keyword in keywords {
      guard add(keyword) else { return nil }
    }
  }

  /// The keywords that apply, in the order the grammar lists them; empty for `none`.
  public var keywords: [String] {
    [
      letterCase?.rawValue,
      isFullWidth ? "full-width" : nil,
      isFullSizeKana ? "full-size-kana" : nil,
      isMathAuto ? "math-auto" : nil,
    ].compactMap(\.self)
  }

  private mutating func add(_ keyword: String) -> Bool {
    if let value = LetterCase(rawValue: keyword), letterCase == nil {
      letterCase = value
    } else if keyword == "full-width", !isFullWidth {
      isFullWidth = true
    } else if keyword == "full-size-kana", !isFullSizeKana {
      isFullSizeKana = true
    } else {
      return false
    }
    return true
  }
}

extension TextTransform: Codable {
  /// Reads `"none"` or a non-empty list of keywords.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    let keywords = try decoder.singleValueContainer().decode([String].self)
    guard !keywords.isEmpty, let value = Self(keywords: keywords) else {
      throw DecodingError.dataCorrupted(
        .init(
          codingPath: decoder.codingPath,
          debugDescription: "\(keywords) is not a value of text-transform"))
    }
    self = value
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if self == .none {
      return try KeywordCoding.encode(keyword: "none", to: encoder)
    }
    var container = encoder.singleValueContainer()
    try container.encode(keywords)
  }
}
