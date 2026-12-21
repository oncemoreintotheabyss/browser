import DOM
import Infra
import StyleOutput

extension StyledDocument {
  /// The HTML `object` elements that have a styled node and a `data`
  /// attribute that is not empty, in tree order: the ones that fetch a
  /// resource (HTML Standard, section 4.8.7, whether rendered or not), for
  /// a caller that loads them
  /// before ``markObjects(in:content:)``.
  public func objectElements(in dom: DOMTree) -> [NodeID] {
    nodes.filter { node in
      dom.kind(of: node) == .element && dom.namespaceURI(of: node) == .htmlNamespace
        && dom.localName(of: node) == "object"
        && dom.attribute(localName: "data", namespace: nil, of: node)?.isEmpty == false
        && styledNode(for: node) != nil
    }
  }

  /// Makes each HTML `object` element for which `content` gives something
  /// a replaced element showing it; `nil` leaves an element as it is.
  ///
  /// [HTML Standard, section 15.4.4](https://html.spec.whatwg.org/multipage/rendering.html#images):
  /// an `object` that represents an image "is expected to be treated as a
  /// replaced element". Whether its `data` turned out to be an image is
  /// the caller's to know, since it fetched it: an `object` whose resource
  /// is still loading, failed, or is not an image keeps its children, its
  /// fallback content (section 4.8.7). Nested navigables are not shown.
  public mutating func markObjects(in dom: DOMTree, content: (NodeID) -> ReplacedContent?) {
    for element in objectElements(in: dom) {
      guard let styled = styledNode(for: element), let replaced = content(element) else {
        continue
      }
      tree.setReplacedContent(replaced, of: styled)
    }
  }
}
