import DOM
import Selectors

/// `SelectorTree` for a `DOMTree`: what lets `Selectors` match against the
/// real document.
///
/// Copied from the `Selectors` test target's conformer, as that package's
/// `AGENT.md` asks, and made public and inlinable so that
/// `SelectorMatcher<DOMSelectorTree>` is specialized across the module
/// boundary. It wraps the tree instead of extending it, so that the state
/// only the host knows has somewhere to live.
///
/// Host state: an element is in a state when `states` says so, and also,
/// from the document itself, `:link` and `:any-link` for an HTML `a` or
/// `area` with an `href` (HTML, section 4.16.3; nothing is ever visited
/// here), and `:defined` for every element that is not an autonomous
/// custom element (there are no custom element definitions yet).
public struct DOMSelectorTree: SelectorTree {
  public let tree: DOMTree

  /// States the embedder says elements are in: hover, focus, form control
  /// state.
  public var states: [NodeID: Set<ElementState>]

  /// Custom states of custom elements, for `:state()`.
  public var customStates: [NodeID: Set<String>]

  public init(
    tree: DOMTree,
    states: [NodeID: Set<ElementState>] = [:],
    customStates: [NodeID: Set<String>] = [:]
  ) {
    self.tree = tree
    self.states = states
    self.customStates = customStates
  }

  // MARK: Structure

  @inlinable
  public func parent(of element: NodeID) -> NodeID? {
    guard let parent = tree.parent(of: element), tree.kind(of: parent) == .element else {
      return nil
    }
    return parent
  }

  @inlinable
  public func previousSibling(of element: NodeID) -> NodeID? {
    var candidate = tree.previousSibling(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.previousSibling(of: node)
    }
    return candidate
  }

  @inlinable
  public func nextSibling(of element: NodeID) -> NodeID? {
    var candidate = tree.nextSibling(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.nextSibling(of: node)
    }
    return candidate
  }

  @inlinable
  public func firstChild(of element: NodeID) -> NodeID? {
    var candidate = tree.firstChild(of: element)
    while let node = candidate, tree.kind(of: node) != .element {
      candidate = tree.nextSibling(of: node)
    }
    return candidate
  }

  @inlinable
  public func isRoot(_ element: NodeID) -> Bool {
    tree.parent(of: element).map { tree.kind(of: $0) == .document } ?? false
  }

  /// No child elements and no text, white space included: what browsers
  /// and web-platform-tests do.
  @inlinable
  public func isEmpty(_ element: NodeID) -> Bool {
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

  @inlinable
  public func localName(of element: NodeID) -> String {
    tree.localName(of: element) ?? ""
  }

  @inlinable
  public func namespace(of element: NodeID) -> String? {
    tree.namespaceURI(of: element)
  }

  @inlinable
  public func id(of element: NodeID) -> String? {
    tree.id(of: element)
  }

  @inlinable
  public func hasClass(_ name: String, _ element: NodeID, ignoringASCIICase: Bool) -> Bool {
    tree.hasClass(name, of: element, ignoringASCIICase: ignoringASCIICase)
  }

  /// The element's classes are its `class` attribute split on ASCII white
  /// space (DOM, section 4.9), split on the UTF-8 bytes since ASCII white
  /// space is never part of another character.
  @inlinable
  public func hasClass(where condition: (Substring) -> Bool, _ element: NodeID) -> Bool {
    guard let classes = tree.attribute(localName: "class", namespace: nil, of: element) else {
      return false
    }
    return classes.utf8.split(whereSeparator: Self.isASCIIWhitespace).contains {
      condition(Substring($0))
    }
  }

  @inlinable
  static func isASCIIWhitespace(_ byte: UInt8) -> Bool {
    byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
  }

  @inlinable
  public func attribute(_ localName: String, namespace: String?, of element: NodeID) -> String? {
    tree.attribute(localName: localName, namespace: namespace, of: element)
  }

  @inlinable
  public func namespacedAttributes(_ localName: String, of element: NodeID) -> [String] {
    tree.attributes(of: element)
      .filter { $0.namespace != nil && $0.localName == localName }
      .map(\.value)
  }

  // MARK: Document

  @inlinable
  public func isHTMLElementInHTMLDocument(_ element: NodeID) -> Bool {
    tree.namespaceURI(of: element) == Namespace.html
      && tree.isHTMLDocument(tree.nodeDocument(of: element))
  }

  @inlinable
  public func isInQuirksModeDocument(_ element: NodeID) -> Bool {
    tree.mode(of: tree.nodeDocument(of: element)) == .quirks
  }

  // MARK: What only the host knows

  public func hasState(_ state: ElementState, _ element: NodeID) -> Bool {
    if states[element]?.contains(state) == true { return true }
    switch state {
    case .anyLink, .link:
      guard tree.namespaceURI(of: element) == Namespace.html else { return false }
      let name = tree.localName(of: element)
      return (name == "a" || name == "area")
        && tree.attribute(localName: "href", namespace: nil, of: element) != nil
    case .checked:
      return isChecked(element)
    case .defined:
      return !(tree.localName(of: element) ?? "").contains("-")
        || tree.namespaceURI(of: element) != Namespace.html
    default:
      return false
    }
  }

  public func hasCustomState(_ name: String, _ element: NodeID) -> Bool {
    customStates[element]?.contains(name) ?? false
  }

  /// The language of the element by HTML's rule ("The lang and xml:lang
  /// attributes"): looking up from the element, the first `xml:lang` in the
  /// XML namespace, or `lang` in no namespace on an HTML or SVG element. An
  /// empty value is a language that is not known. The pragma-set default
  /// language and HTTP's `Content-Language` are not known here.
  public func language(of element: NodeID) -> String? {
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
  /// right when there is none. HTML's `dir=auto` is not supported.
  public func directionality(of element: NodeID) -> Directionality? {
    var candidate: NodeID? = element
    while let node = candidate {
      switch tree.attribute(localName: "dir", namespace: nil, of: node)?.lowercased() {
      case "ltr": return .leftToRight
      case "rtl": return .rightToLeft
      default: candidate = parent(of: node)
      }
    }
    return .leftToRight
  }

  /// `:checked` (HTML, section 4.16.3) from the content attributes alone:
  /// a checkbox or radio button's checkedness starts as whether it has a
  /// `checked` attribute, and an option's selectedness as whether it has
  /// `selected`. The embedder passes `.checked` in `states` once a user
  /// has changed one.
  private func isChecked(_ element: NodeID) -> Bool {
    guard tree.namespaceURI(of: element) == Namespace.html else { return false }
    switch tree.localName(of: element) {
    case "input":
      let type = tree.attribute(localName: "type", namespace: nil, of: element)?.lowercased()
      return (type == "checkbox" || type == "radio")
        && tree.attribute(localName: "checked", namespace: nil, of: element) != nil
    case "option":
      return tree.attribute(localName: "selected", namespace: nil, of: element) != nil
    default:
      return false
    }
  }

  private func declaredLanguage(of element: NodeID) -> String? {
    if let value = tree.attribute(localName: "lang", namespace: Namespace.xml, of: element) {
      return value
    }
    let namespace = tree.namespaceURI(of: element)
    guard namespace == Namespace.html || namespace == Namespace.svg else { return nil }
    return tree.attribute(localName: "lang", namespace: nil, of: element)
  }
}
