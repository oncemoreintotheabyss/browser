import ArticleExtraction
import ConformanceRunner
import Infra

/// A test page's `expected-metadata.json`.
struct ReadabilityMetadata: Decodable {
  private enum Key: String, CaseIterable, CodingKey {
    case byline
    case dir
    case excerpt
    case lang
    case publishedTime
    case readerable
    case siteName
    case title

    var articlePart: KeyPath<Article, String?>? {
      switch self {
      case .byline: \.byline
      case .dir: \.direction?.rawValue
      case .excerpt: \.excerpt
      case .lang: \.language
      case .publishedTime: \.publishedTime
      case .readerable: nil
      case .siteName: \.siteName
      case .title: \.title
      }
    }
  }

  /// The text expected of each part the file has, nil where it says there is none.
  private var expected: [Key: String?] = [:]

  init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: Key.self)
    for key in values.allKeys where key != .readerable {
      expected[key] = .some(try values.decodeIfPresent(String.self, forKey: key))
    }
    if values.contains(.readerable) { expected[.readerable] = .some(nil) }
  }

  func results(comparedWith article: Article?) -> [CaseResult] {
    Key.allCases.compactMap { key in
      guard let text = expected[key] else { return nil }
      guard let part = key.articlePart else {
        // Not run: Tests/SupportDecisions/ says why.
        return CaseResult(id: key.rawValue, outcome: .skip(.other("decided against")))
      }
      return CaseResult(id: key.rawValue, outcome: outcome(expecting: text, of: part, in: article))
    }
  }

  /// Whitespace is collapsed on both sides, and no text counts as none.
  private func outcome(
    expecting text: String?, of part: KeyPath<Article, String?>, in article: Article?
  ) -> Outcome {
    guard let article else { return .fail(expected: text ?? "none", actual: "no article") }
    return .comparing(
      expected: text?.strippingAndCollapsingASCIIWhitespace() ?? "",
      actual: article[keyPath: part]?.strippingAndCollapsingASCIIWhitespace() ?? "")
  }
}
