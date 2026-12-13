import DOM
import Selectors

/// `SelectorTree` for the real `DOMTree`.
///
/// It lives in the tests because the library must not depend on `DOM`. The
/// Style package, or whichever package first owns both a `DOMTree` and the
/// state of its elements, should take a copy: everything up to
/// "What only the host knows" is right as it is, and that last part is a
/// stand-in that reads attributes where the real one asks the document.
///
/// It wraps the tree instead of extending it, so that the host state has
/// somewhere to live and `DOMTree` does not gain a conformance that two
/// packages could each declare.
///
/// In a library, make the type and its methods `public` and `@inlinable`
/// (and `tree` `@usableFromInline` or `public`), so that the matcher is
/// specialized for it across the module boundary. Here the tests and the
/// conformer are one module, so nothing is marked.
struct DOMSelectorTree: SelectorTree {
  let tree: DOMTree

  /// The states the test says each element is in. A real host answers from
  /// the document: focus, hover, form control state, link history.
  var states: [NodeID: Set<ElementState>] = [:]

  /// The custom states the test says each custom element has. A real host
  /// answers from the element's `CustomStateSet`.
  var customStates: [NodeID: Set<String>] = [:]

  // MARK: Structure

  func parent(of element: NodeID) -> NodeID? {
    guard let parent = tree.parent(of: element), tree.kind(of: parent) == .element else {
      return nil
    }
    return parent
  }

  func previousSibling(of element: NodeID) -> NodeID? {
    var candidate = tree.previousSibling(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.previousSibling(of: node)
    }
    return candidate
  }

  func nextSibling(of element: NodeID) -> NodeID? {
    var candidate = tree.nextSibling(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.nextSibling(of: node)
    }
    return candidate
  }

  func firstChild(of element: NodeID) -> NodeID? {
    var candidate = tree.firstChild(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.nextSibling(of: node)
    }
    return candidate
  }

  func isRoot(_ element: NodeID) -> Bool {
    tree.parent(of: element).map { tree.kind(of: $0) == .document } ?? false
  }

  /// No child elements and no text, white space included: what browsers
  /// and web-platform-tests do. See ``SelectorTree/isEmpty(_:)``.
  func isEmpty(_ element: NodeID) -> Bool {
    var candidate = tree.firstChild(of: element)
    while let node = candidate {
      switch tree.kind(of: node) {
      case .element:
        return false
      case .cdataSection, .text:
        if tree.data(of: node)?.isEmpty == false {
          return false
        }
      default:
        break
      }
      candidate = tree.nextSibling(of: node)
    }
    return true
  }

  // MARK: Names

  func localName(of element: NodeID) -> String {
    tree.localName(of: element) ?? ""
  }

  func namespace(of element: NodeID) -> String? {
    tree.namespaceURI(of: element)
  }

  func id(of element: NodeID) -> String? {
    tree.id(of: element)
  }

  func hasClass(_ name: String, _ element: NodeID, ignoringASCIICase: Bool) -> Bool {
    tree.hasClass(name, of: element, ignoringASCIICase: ignoringASCIICase)
  }

  func hasClass(where condition: (Substring) -> Bool, _ element: NodeID) -> Bool {
    let classes = tree.attribute(localName: "class", namespace: nil, of: element) ?? ""
    let whitespace: Set<Character> = ["\t", "\n", "\u{0C}", "\r", " "]
    return classes.split(whereSeparator: { whitespace.contains($0) }).contains(where: condition)
  }

  func attribute(_ localName: String, namespace: String?, of element: NodeID) -> String? {
    tree.attribute(localName: localName, namespace: namespace, of: element)
  }

  func namespacedAttributes(_ localName: String, of element: NodeID) -> [String] {
    tree.attributes(of: element)
      .filter { $0.namespace != nil && $0.localName == localName }
      .map(\.value)
  }

  // MARK: Document

  func isHTMLElementInHTMLDocument(_ element: NodeID) -> Bool {
    tree.namespaceURI(of: element) == Namespace.html
      && tree.isHTMLDocument(tree.nodeDocument(of: element))
  }

  func isInQuirksModeDocument(_ element: NodeID) -> Bool {
    tree.mode(of: tree.nodeDocument(of: element)) == .quirks
  }

  // MARK: What only the host knows

  func hasState(_ state: ElementState, _ element: NodeID) -> Bool {
    states[element]?.contains(state) ?? false
  }

  func hasCustomState(_ name: String, _ element: NodeID) -> Bool {
    customStates[element]?.contains(name) ?? false
  }

  /// The language of the element by HTML's rule ("The lang and xml:lang
  /// attributes"): looking up from the element, the first `xml:lang` in the
  /// XML namespace, or `lang` in no namespace on an HTML or SVG element. An
  /// empty value is a language that is not known. HTML's rule also falls
  /// back on the document's pragma-set default language and on HTTP, which
  /// this stand-in does not know.
  func language(of element: NodeID) -> String? {
    var candidate: NodeID? = element
    while let node = candidate {
      if let value = declaredLanguage(of: node) {
        return value
      }
      candidate = parent(of: node)
    }
    return nil
  }

  /// The nearest `dir` attribute that says `ltr` or `rtl`, and left to
  /// right when there is none. HTML's rule also knows `dir=auto`.
  func directionality(of element: NodeID) -> Directionality? {
    switch nearestAttribute("dir", from: element) {
    case "rtl": .rightToLeft
    default: .leftToRight
    }
  }

  /// The language the element's own attributes say, if they say one.
  private func declaredLanguage(of element: NodeID) -> String? {
    if let value = tree.attribute(localName: "lang", namespace: Namespace.xml, of: element) {
      return value
    }
    let namespace = tree.namespaceURI(of: element)
    guard namespace == Namespace.html || namespace == Namespace.svg else { return nil }
    return tree.attribute(localName: "lang", namespace: nil, of: element)
  }

  private func nearestAttribute(_ name: String, from element: NodeID) -> String? {
    var candidate: NodeID? = element
    while let node = candidate {
      if let value = tree.attribute(localName: name, namespace: nil, of: node) {
        return value
      }
      candidate = parent(of: node)
    }
    return nil
  }
}
