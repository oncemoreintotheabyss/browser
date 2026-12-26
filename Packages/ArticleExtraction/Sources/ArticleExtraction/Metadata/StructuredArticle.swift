import DOM
import Infra

/// The article a page describes in JSON-LD, with schema.org's words.
///
/// https://schema.org/Article
struct StructuredArticle {
  private let properties: InfraValue.OrderedMap
  private let documentTitle: DocumentTitle

  /// The first article the page describes, or nil when it describes none.
  init?(of page: Page, documentTitle: DocumentTitle) {
    guard let properties = page.linkedDataItems.first(where: \.isArticle) else { return nil }
    self.properties = properties
    self.documentTitle = documentTitle
  }

  /// The names of the people and organizations that wrote it. schema.org allows nothing else
  /// as an author; the text some pages give instead is as often an account's name.
  var author: String? { names(of: "author").joinedWithoutRepeats }

  var datePublished: String? { properties.text("datePublished") }

  var description: String? { properties.text("description") }

  var publisher: String? { names(of: "publisher").first }

  /// The headline, or the name when the document's title starts with that and does not have
  /// the headline: some pages give a description as the headline, and others the site's name
  /// as the name.
  var title: String? {
    let headline = properties.text("headline")
    guard let name = properties.text("name") else { return headline }
    guard let headline, let documentTitle = documentTitle.text else { return headline ?? name }
    let isNamed = documentTitle.hasPrefix(name) && !documentTitle.contains(headline)
    return isNamed ? name : headline
  }

  /// The names of the people or organizations that `property` holds.
  private func names(of property: String) -> [String] {
    properties[property]?.items.compactMap(\.map).compactMap { $0.text("name") } ?? []
  }
}
