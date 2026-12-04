import CSSParser
import DOM

/// The stylesheets a document brings itself: its `style` elements, in tree
/// order.
///
/// HTML, section 4.2.6, "The style element": the element's child text
/// content is a CSS style sheet when its `type` attribute is absent, empty,
/// or `text/css` (ASCII case-insensitive); its `media` attribute limits
/// where it applies. SVG's `style` element works the same way.
///
/// `<link rel=stylesheet>` and `@import` need a loader, which the style
/// stage does not have: whoever fetches stylesheets parses them with
/// `Stylesheet(parsing:origin:)` and passes them to `StyleResolver` in
/// document order with these.
public enum DocumentStylesheets {
  public static func authorStylesheets(in tree: DOMTree, document: NodeID) -> [Stylesheet] {
    var sheets: [Stylesheet] = []
    for node in tree.descendants(of: document) where tree.kind(of: node) == .element {
      guard tree.localName(of: node) == "style" else { continue }
      let namespace = tree.namespaceURI(of: node)
      guard namespace == Namespace.html || namespace == Namespace.svg else { continue }
      if let type = tree.attribute(localName: "type", namespace: nil, of: node),
        !type.isEmpty, type.lowercased() != "text/css"
      {
        continue
      }
      var sheet = Stylesheet(parsing: childText(of: node, in: tree), origin: .author)
      if let media = tree.attribute(localName: "media", namespace: nil, of: node) {
        sheet.limit(to: MediaQueryParser.parseList(media))
      }
      sheets.append(sheet)
    }
    return sheets
  }

  /// "Child text content": the data of the element's text children.
  private static func childText(of element: NodeID, in tree: DOMTree) -> String {
    tree.children(of: element)
      .filter { tree.kind(of: $0) == .text || tree.kind(of: $0) == .cdataSection }
      .compactMap { tree.data(of: $0) }
      .joined()
  }
}

extension Stylesheet {
  /// Makes every rule apply only where `media` matches, as a `media`
  /// attribute does for a whole stylesheet.
  mutating func limit(to media: MediaQueryList) {
    for index in items.indices {
      switch items[index] {
      case .layer(let name, let conditions):
        items[index] = .layer(name, conditions: [media] + conditions)
      case .styleRule(var rule):
        rule.conditions.insert(media, at: 0)
        items[index] = .styleRule(rule)
      }
    }
  }
}

extension MediaQueryParser {
  /// Parses the text of a `media` attribute.
  static func parseList(_ text: String) -> MediaQueryList {
    var parser = CSSSyntaxParser(text)
    return parseList(parser.parseComponentValueList())
  }
}
