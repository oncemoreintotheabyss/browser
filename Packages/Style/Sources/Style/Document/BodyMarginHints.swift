import DOM
import StyleOutput

/// The presentational hints for the margins of `body`.
///
/// [HTML Standard, section 15.3.2](https://html.spec.whatwg.org/multipage/rendering.html#the-page):
/// "the first attribute that exists maps to the pixel length property on the
/// body element. If none of the attributes for a property are found, or if
/// the value of the attribute that was found cannot be parsed successfully,
/// then a default value of 8px is expected to be used". The default is a
/// user-agent rule.
///
/// Not yet: the attributes of the `iframe` or `frame` the page is in.
enum BodyMarginHints {
  static func declarations(of body: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    let vertical = margins(
      [.marginBottom, .marginTop], from: ["marginheight", "topmargin"], of: body, in: dom)
    let horizontal = margins(
      [.marginLeft, .marginRight], from: ["marginwidth", "leftmargin"], of: body, in: dom)
    return vertical + horizontal
  }

  private static func margins(
    _ properties: [StyleProperty], from names: [String], of body: NodeID, in dom: DOMTree
  ) -> [CascadeDeclaration] {
    let values = names.lazy.compactMap { dom.attribute(localName: $0, namespace: nil, of: body) }
    guard let pixels = values.first.flatMap(NonNegativeInteger.parse) else { return [] }
    let length = SpecifiedValue.length(SpecifiedLength(Double(pixels), .pixels))
    return properties.map {
      CascadeDeclaration(
        PropertyDeclaration(property: .physical($0), value: .specified(length)),
        isImportant: false)
    }
  }
}
