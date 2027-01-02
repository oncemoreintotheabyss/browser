import DOM
import Infra
import StyleOutput

/// The system colors a page sets for its links: the `link`, `vlink`, and
/// `alink` attributes of its `body`, which are the document's `LinkText`,
/// `VisitedText`, and `ActiveText` whatever the color scheme.
///
/// [HTML Standard, section 15.3.2](https://html.spec.whatwg.org/multipage/rendering.html#the-page)
struct LinkColors {
  /// The colors set, by the system color's name in lowercase.
  private var colors: [String: AbsoluteColor] = [:]

  /// No colors set: every system color is the browser's.
  init() {}

  /// What the `body` child of `root`, the root element, sets. The standard
  /// leaves open what other `body` elements do; here they do nothing.
  init(root: NodeID, in dom: DOMTree) {
    let body = dom.children(of: root).first {
      dom.localName(of: $0) == "body" && dom.namespaceURI(of: $0) == .htmlNamespace
    }
    guard let body else { return }
    for (attribute, name) in Self.names {
      colors[name] = dom.attribute(localName: attribute, namespace: nil, of: body)
        .flatMap(LegacyColor.parse)
    }
  }

  /// The system color `name`, in lowercase, when the page sets it.
  subscript(name: String) -> AbsoluteColor? { colors[name] }

  private static let names = [
    ("alink", "activetext"), ("link", "linktext"), ("vlink", "visitedtext"),
  ]
}
