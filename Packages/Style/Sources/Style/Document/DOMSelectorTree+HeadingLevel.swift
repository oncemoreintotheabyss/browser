import DOM
import Infra
import Selectors

extension DOMSelectorTree {
  /// HTML's computed heading level
  /// ([section 4.3.11.1](https://html.spec.whatwg.org/multipage/sections.html#heading-levels-&-offsets)):
  /// the digit of an `h1` to `h6`, plus its computed heading offset, and
  /// never more than 9.
  public func headingLevel(of element: NodeID) -> Int? {
    guard tree.namespaceURI(of: element) == .htmlNamespace else { return nil }
    let digit: Int
    switch tree.localName(of: element) {
    case "h1": digit = 1
    case "h2": digit = 2
    case "h3": digit = 3
    case "h4": digit = 4
    case "h5": digit = 5
    case "h6": digit = 6
    default: return nil
    }
    return min(digit + headingOffset(of: element), 9)
  }

  /// The computed heading offset: the `headingoffset` of the element and
  /// each ancestor element, parsed by the rules for parsing non-negative
  /// integers (an error is 0), up to and including the nearest one with
  /// `headingreset`. There is no shadow DOM, so the walk never meets a
  /// shadow root.
  private func headingOffset(of element: NodeID) -> Int {
    var offset = 0
    var candidate: NodeID? = element
    while let node = candidate {
      guard tree.namespaceURI(of: node) == .htmlNamespace else {
        candidate = parent(of: node)
        continue
      }
      let value = tree.attribute(localName: "headingoffset", namespace: nil, of: node)
      // Held at 9, the most a level can be, so a long chain cannot overflow.
      offset = min(offset + min(value.flatMap(NonNegativeInteger.parse) ?? 0, 9), 9)
      if tree.attribute(localName: "headingreset", namespace: nil, of: node) != nil {
        return offset
      }
      candidate = parent(of: node)
    }
    return offset
  }
}
