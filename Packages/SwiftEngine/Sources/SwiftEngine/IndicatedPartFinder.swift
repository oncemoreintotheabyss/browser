import DOM

/// What a URL's fragment points at in a document.
enum IndicatedPart: Equatable {
  /// The top of the document: an empty fragment, or `top`.
  case topOfTheDocument

  /// An element: the one with that identifier, or an `a` with that name.
  case element(NodeID)
}

/// Finds the indicated part of a document for a fragment.
///
/// https://html.spec.whatwg.org/multipage/browsing-the-web.html#find-a-potential-indicated-element
struct IndicatedPartFinder: Sendable {
  let tree: DOMTree
  let document: NodeID

  /// The indicated part for `fragment` (percent-encoded, without the `#`),
  /// or nil when there is none and so nothing to scroll to. The fragment is
  /// tried as it is, then percent-decoded, and only then compared with
  /// `top`.
  func indicatedPart(for fragment: String) -> IndicatedPart? {
    if fragment.isEmpty { return .topOfTheDocument }
    if let element = potentialIndicatedElement(for: fragment) { return .element(element) }
    let decoded = FragmentDecoding.percentDecoded(fragment)
    if let element = potentialIndicatedElement(for: decoded) { return .element(element) }
    let isTop = decoded.allSatisfy(\.isASCII) && decoded.lowercased() == "top"
    return isTop ? .topOfTheDocument : nil
  }

  /// The first element in tree order whose identifier is `fragment`, or
  /// else the first HTML `a` element whose `name` is.
  private func potentialIndicatedElement(for fragment: String) -> NodeID? {
    let nodes = tree.descendants(of: document)
    if let identified = nodes.first(where: { tree.attribute("id", of: $0) == fragment }) {
      return identified
    }
    return nodes.first { node in
      tree.localName(of: node) == "a" && tree.namespaceURI(of: node) == Namespace.html
        && tree.attribute("name", of: node) == fragment
    }
  }
}
