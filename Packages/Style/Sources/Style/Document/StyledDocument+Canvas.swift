import DOM
import Infra
import StyleOutput

extension StyledDocument {
  /// Makes every HTML `canvas` element a replaced element with nothing to
  /// draw yet, whose natural size is its bitmap's, when scripts run or ran
  /// (`scripting` is `enabled` or `initialOnly`).
  ///
  /// [HTML Standard, section 4.12.5](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element):
  /// a `canvas` represents embedded content when scripting is enabled, and
  /// its fallback content when it is disabled, so with `scripting: .none` it
  /// stays an ordinary element showing its children, as the user-agent
  /// stylesheet shows `noscript`.
  ///
  /// [HTML Standard, section 15.4.1](https://html.spec.whatwg.org/multipage/rendering.html#embedded-content-rendering-rules):
  /// a `canvas` that represents embedded content "is expected to be treated
  /// as a replaced element whose content is the element's bitmap, if any,
  /// or else a transparent black bitmap with the same natural dimensions as
  /// the element's bitmap". There is no 2D context yet, so there is never a
  /// bitmap to draw, only its size (section 4.12.5): the `width` and
  /// `height` attributes, 300 by 150 when absent or not a non-negative
  /// integer.
  mutating func markCanvases(in dom: DOMTree, scripting: MediaScripting) {
    guard scripting != .none else { return }

    for element in nodes
    where dom.localName(of: element) == "canvas" && dom.namespaceURI(of: element) == .htmlNamespace
    {
      guard let styled = styledNode(for: element) else { continue }
      let width = Self.canvasDimension("width", of: element, in: dom) ?? 300
      let height = Self.canvasDimension("height", of: element, in: dom) ?? 150
      tree.setReplacedContent(
        ReplacedContent(naturalWidth: width, naturalHeight: height), of: styled)
    }
  }

  private static func canvasDimension(
    _ name: String,
    of element: NodeID,
    in dom: DOMTree
  ) -> Double? {
    dom.attribute(localName: name, namespace: nil, of: element)
      .flatMap(NonNegativeInteger.parse).map(Double.init)
  }
}
