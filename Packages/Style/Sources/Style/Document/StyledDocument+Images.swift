import DOM
import Infra
import StyleOutput

extension StyledDocument {
  /// The HTML `img` elements that have a styled node, in tree order: the
  /// elements ``markImages(in:content:)`` makes replaced, for a caller that
  /// loads their images first.
  public func imageElements(in dom: DOMTree) -> [NodeID] {
    nodes.filter { node in
      dom.kind(of: node) == .element && dom.namespaceURI(of: node) == .htmlNamespace
        && dom.localName(of: node) == "img" && styledNode(for: node) != nil
    }
  }

  /// Makes every HTML `img` element a replaced element showing what
  /// `content` gives for it: its image and natural size once loaded, or
  /// `ReplacedContent()` while it is not.
  ///
  /// [HTML Standard, section 15.4.4](https://html.spec.whatwg.org/multipage/rendering.html#images):
  /// an `img` that represents an image "is expected to be treated as a
  /// replaced element", and one that "represents nothing" but whose image
  /// may still come, as one "whose dimensions are those given by its
  /// width and height attributes" (which ``ImageDimensions`` put in its
  /// style). Showing an `img`'s `alt` text in place of an image that failed
  /// is not done yet: such an element stays replaced and shows nothing.
  public mutating func markImages(in dom: DOMTree, content: (NodeID) -> ReplacedContent) {
    for element in imageElements(in: dom) {
      guard let styled = styledNode(for: element) else { continue }
      tree.setReplacedContent(content(element), of: styled)
    }
  }
}
