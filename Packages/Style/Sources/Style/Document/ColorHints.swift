import DOM
import Infra
import StyleOutput

/// The presentational hints for colors and background images: `bgcolor` and
/// `background` on `body`, `table`, and a table's parts, `text` on `body`,
/// `bordercolor` on `table`, and `color` on `font`.
///
/// [HTML Standard, sections 15.3.1, 15.3.4, and 15.3.8](https://html.spec.whatwg.org/multipage/rendering.html#the-page)
enum ColorHints {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    switch dom.localName(of: element) {
    case "body":
      return background(of: element, in: dom) + color("text", of: element, in: dom, [.color])
    case "font":
      return color("color", of: element, in: dom, [.color])
    case "table":
      return background(of: element, in: dom)
        + color("bordercolor", of: element, in: dom, borderColors)
    case "tbody", "td", "tfoot", "th", "thead", "tr":
      return background(of: element, in: dom)
    default:
      return []
    }
  }

  private static let borderColors: [StyleProperty] = [
    .borderBottomColor, .borderLeftColor, .borderRightColor, .borderTopColor,
  ]

  private static func background(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    var declarations = color("bgcolor", of: element, in: dom, [.backgroundColor])
    if let url = dom.attribute(localName: "background", namespace: nil, of: element), !url.isEmpty {
      let image = BackgroundLayerValue.image(.url(ImageReference(url: url)))
      declarations.append(declaration(.backgroundImage, .backgroundLayers([image])))
    }
    return declarations
  }

  /// The attribute `name` as the value of each of `properties`.
  private static func color(
    _ name: String, of element: NodeID, in dom: DOMTree, _ properties: [StyleProperty]
  ) -> [CascadeDeclaration] {
    guard let text = dom.attribute(localName: name, namespace: nil, of: element),
      let color = LegacyColor.parse(text)
    else { return [] }
    return properties.map { declaration($0, .color(.absolute(color))) }
  }

  private static func declaration(_ property: StyleProperty, _ value: SpecifiedValue)
    -> CascadeDeclaration
  {
    CascadeDeclaration(
      PropertyDeclaration(property: .physical(property), value: .specified(value)),
      isImportant: false)
  }
}
