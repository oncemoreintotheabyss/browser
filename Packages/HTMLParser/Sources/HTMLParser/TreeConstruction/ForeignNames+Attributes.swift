extension ForeignNames {
  /// The attribute as it goes on an element in `namespace`: "adjust MathML attributes" or
  /// "adjust SVG attributes", then "adjust foreign attributes"
  /// (https://html.spec.whatwg.org/multipage/parsing.html#adjust-foreign-attributes).
  static func adjusted(_ attribute: HTMLAttribute, in namespace: HTMLNamespace) -> HTMLTreeAttribute
  {
    if let namespaced = namespacedAttributes[attribute.name] {
      return HTMLTreeAttribute(
        namespace: namespaced.namespace,
        prefix: namespaced.prefix,
        localName: namespaced.localName,
        value: attribute.value
      )
    }
    return HTMLTreeAttribute(localName: name(of: attribute, in: namespace), value: attribute.value)
  }

  private static func name(of attribute: HTMLAttribute, in namespace: HTMLNamespace) -> String {
    switch namespace {
    case .html: attribute.name
    case .mathML: attribute.name == "definitionurl" ? "definitionURL" : attribute.name
    case .svg: svgAttributes[attribute.name] ?? attribute.name
    }
  }

  private struct NamespacedAttribute {
    var namespace: HTMLAttributeNamespace
    var prefix: String?
    var localName: String
  }

  private static let namespacedAttributes: [String: NamespacedAttribute] = [
    "xlink:actuate": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "actuate"),
    "xlink:arcrole": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "arcrole"),
    "xlink:href": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "href"),
    "xlink:role": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "role"),
    "xlink:show": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "show"),
    "xlink:title": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "title"),
    "xlink:type": NamespacedAttribute(namespace: .xlink, prefix: "xlink", localName: "type"),
    "xml:lang": NamespacedAttribute(namespace: .xml, prefix: "xml", localName: "lang"),
    "xml:space": NamespacedAttribute(namespace: .xml, prefix: "xml", localName: "space"),
    "xmlns": NamespacedAttribute(namespace: .xmlns, prefix: nil, localName: "xmlns"),
    "xmlns:xlink": NamespacedAttribute(namespace: .xmlns, prefix: "xmlns", localName: "xlink"),
  ]
}
