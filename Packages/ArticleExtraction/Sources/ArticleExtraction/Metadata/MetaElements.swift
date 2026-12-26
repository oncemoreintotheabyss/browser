import DOM
import Infra

/// What a page's `meta` elements say, by name.
///
/// HTML's names, Dublin Core, and Twitter's cards go in `name`; Open Graph and other RDFa
/// vocabularies in `property`, which holds a list of names. Pages mix the two up, so each
/// name is looked for in both, `property` first.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#the-meta-element
/// https://ogp.me
/// https://www.dublincore.org/specifications/dublin-core/dcq-html/
struct MetaElements {
  private var names: [String: [String]] = [:]
  private var properties: [String: [String]] = [:]

  init(of page: Page) {
    let dom = page.tree.dom
    for element in dom.elements(withTagName: "meta", in: page.document) {
      guard let content = dom.attribute("content", of: element)?.decodingCharacterReferences,
        let text = content.nonEmptyText
      else { continue }
      if let name = dom.attribute("name", of: element)?.nonEmptyText {
        names[name.asciiLowercased(), default: []].append(text)
      }
      let list = dom.attribute("property", of: element)?.splitOnASCIIWhitespace() ?? []
      for property in list {
        properties[property.asciiLowercased(), default: []].append(text)
      }
    }
  }

  var author: String? {
    let creators = values(ofFirst: ["dc:creator", "dc.creator", "dcterms.creator"])
    let authors = creators.isEmpty ? values(ofFirst: ["author", "parsely-author"]) : creators
    return authors.isEmpty ? openGraphAuthor : authors.joinedWithoutRepeats
  }

  var description: String? {
    value(
      ofFirst: [
        "dc:description", "dc.description", "dcterms.description", "og:description",
        "description", "twitter:description",
      ])
  }

  var publishedTime: String? {
    value(ofFirst: ["article:published_time", "parsely-pub-date"])
  }

  var siteName: String? {
    value(ofFirst: ["og:site_name"])
  }

  var title: String? {
    value(
      ofFirst: [
        "dc:title", "dc.title", "dcterms.title", "og:title", "twitter:title", "parsely-title",
      ])
  }

  /// Open Graph's `article:author` is the address of a profile, which names nobody. Many
  /// pages give the name there instead.
  private var openGraphAuthor: String? {
    let authors = properties["article:author", default: []]
    return authors.filter { !$0.contains("://") }.joinedWithoutRepeats
  }

  private func value(ofFirst keys: [String]) -> String? {
    values(ofFirst: keys).first
  }

  /// Every value of the first of `keys` the page has.
  private func values(ofFirst keys: [String]) -> [String] {
    keys.lazy
      .map { properties[$0] ?? names[$0] ?? [] }
      .first { !$0.isEmpty } ?? []
  }
}
