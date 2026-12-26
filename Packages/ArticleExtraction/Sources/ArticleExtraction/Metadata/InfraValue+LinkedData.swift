import Infra

extension InfraValue {
  /// The values of a JSON-LD property, which holds one value or a list of them.
  var items: [InfraValue] {
    if case .list(let items) = self { items } else { [self] }
  }

  var map: OrderedMap? {
    if case .orderedMap(let map) = self { map } else { nil }
  }

  var string: String? {
    if case .string(let string) = self { string } else { nil }
  }
}

extension InfraValue.OrderedMap {
  /// Whether this item is an article: schema.org's `Article` or a type under it.
  ///
  /// https://schema.org/Article
  var isArticle: Bool {
    let types = self["@type"]?.items.compactMap(\.string) ?? []
    return types.contains(where: Self.articleTypes.contains)
  }

  /// The first text of `property`, or nil when it has none.
  func text(_ property: String) -> String? {
    self[property]?.items.lazy
      .compactMap(\.string)
      .compactMap(\.decodingCharacterReferences.nonEmptyText)
      .first
  }

  private static let articleTypes: Set<String> = [
    "APIReference",
    "AdvertiserContentArticle",
    "AnalysisNewsArticle",
    "Article",
    "AskPublicNewsArticle",
    "BackgroundNewsArticle",
    "BlogPosting",
    "DiscussionForumPosting",
    "LiveBlogPosting",
    "MedicalScholarlyArticle",
    "NewsArticle",
    "OpinionNewsArticle",
    "Report",
    "ReportageNewsArticle",
    "ReviewNewsArticle",
    "SatiricalArticle",
    "ScholarlyArticle",
    "SocialMediaPosting",
    "TechArticle",
  ]
}
