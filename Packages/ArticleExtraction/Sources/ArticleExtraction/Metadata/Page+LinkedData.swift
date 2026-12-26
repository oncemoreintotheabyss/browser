import DOM
import Infra

extension Page {
  /// The items of every JSON-LD script of the page that uses schema.org's words.
  ///
  /// https://www.w3.org/TR/json-ld11/#embedding-json-ld-in-html-documents
  var linkedDataItems: [InfraValue.OrderedMap] {
    tree.dom.elements(withTagName: "script", in: document)
      .filter { element in
        tree.dom.attribute("type", of: element)?.nonEmptyText?
          .isASCIICaseInsensitiveMatch("application/ld+json") ?? false
      }
      .compactMap { tree.dom.textContent(of: $0) }
      .compactMap { InfraValue.parseJSONString($0.withoutCDATAMarkers) }
      .flatMap(\.items)
      .compactMap(\.map)
      .filter { $0["@context"]?.isSchemaContext ?? false }
      .flatMap { $0["@graph"]?.items.compactMap(\.map) ?? [$0] }
  }
}

extension String {
  /// The text between `<![CDATA[` and `]]>`, which pages that are also meant to be read as
  /// XML put around a script.
  fileprivate var withoutCDATAMarkers: String {
    let text = strippingLeadingAndTrailingASCIIWhitespace()
    guard text.hasPrefix("<![CDATA["), text.hasSuffix("]]>") else { return text }
    return String(text.dropFirst(9).dropLast(3))
  }
}

extension InfraValue {
  /// Whether this JSON-LD context makes schema.org the source of an item's words.
  fileprivate var isSchemaContext: Bool {
    switch self {
    case .list(let contexts): contexts.contains(where: \.isSchemaContext)
    case .orderedMap(let context): context["@vocab"]?.isSchemaContext ?? false
    case .string(let address): address.isSchemaAddress
    case .boolean, .null, .number: false
    }
  }
}

extension String {
  fileprivate var isSchemaAddress: Bool {
    [
      "http://schema.org", "http://schema.org/", "http://www.schema.org",
      "https://schema.org", "https://schema.org/", "https://www.schema.org",
    ].contains(self)
  }
}
