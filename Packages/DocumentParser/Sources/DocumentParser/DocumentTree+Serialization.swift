import DOM
import Infra

/// The HTML fragment serialization algorithm: what `innerHTML` returns for an element of an
/// HTML document. https://html.spec.whatwg.org/multipage/parsing.html#serialising-html-fragments
///
/// Shadow roots, custom element registries, and `is` values do not exist yet, so the steps
/// for them are left out.
extension DocumentTree {
  /// Elements that serialize as void: the void elements, and `basefont`, `bgsound`, `frame`,
  /// `keygen`, and `param`.
  static let serializesAsVoid: Set<String> = [
    "area",
    "base",
    "basefont",
    "bgsound",
    "br",
    "col",
    "embed",
    "frame",
    "hr",
    "img",
    "input",
    "keygen",
    "link",
    "meta",
    "param",
    "source",
    "track",
    "wbr",
  ]

  /// Elements whose text children are written literally, without escaping.
  static let literalTextParents: Set<String> = [
    "iframe",
    "noembed",
    "noframes",
    "plaintext",
    "script",
    "style",
    "xmp",
  ]

  private enum SerializationStep {
    case node(NodeID)
    case endTag(String)
  }

  /// Serializes the children of `node` (an element, document, or document fragment), not
  /// `node` itself. For a `template`, its template contents are serialized.
  ///
  /// `isScriptingEnabled` says whether scripting is enabled for the nodes, which decides
  /// whether the text inside `noscript` is written literally. It is false for a document
  /// without a browsing context, which is every document today.
  public func serializeHTMLFragment(of node: NodeID, isScriptingEnabled: Bool = false) -> String {
    if dom.isHTMLElement(node, namedOneOf: Self.serializesAsVoid) { return "" }
    var output = ""
    // An explicit stack instead of the standard's recursion: markup can nest deeper than
    // the call stack.
    var steps = childSteps(of: node)
    while let step = steps.popLast() {
      switch step {
      case .endTag(let tagName):
        output += "</\(tagName)>"
      case .node(let current):
        output += serialization(of: current, isScriptingEnabled: isScriptingEnabled)
        guard dom.kind(of: current) == .element,
          !dom.isHTMLElement(current, namedOneOf: Self.serializesAsVoid)
        else { continue }
        steps.append(.endTag(tagName(of: current)))
        steps += childSteps(of: current)
      }
    }
    return output
  }

  /// Serializes `node` itself with its descendants: the HTML fragment serialization of a
  /// fictional node whose only child is `node`, which is what `outerHTML` returns for an
  /// element. A document or document fragment serializes as its children.
  ///
  /// https://w3c.github.io/DOM-Parsing/#dom-element-outerhtml
  public func serializeHTML(of node: NodeID, isScriptingEnabled: Bool = false) -> String {
    let children = serializeHTMLFragment(of: node, isScriptingEnabled: isScriptingEnabled)
    let own = serialization(of: node, isScriptingEnabled: isScriptingEnabled)
    guard dom.kind(of: node) == .element else { return own + children }
    if dom.isHTMLElement(node, namedOneOf: Self.serializesAsVoid) { return own }
    return own + children + "</\(tagName(of: node))>"
  }

  /// The children to serialize, in reverse so that popping gives tree order.
  private func childSteps(of node: NodeID) -> [SerializationStep] {
    let parent = templateContents(of: node) ?? node
    return dom.children(of: parent).reversed().map { .node($0) }
  }

  /// The text for one node: a start tag for an element, everything for any other node.
  private func serialization(of node: NodeID, isScriptingEnabled: Bool) -> String {
    switch dom.kind(of: node) {
    case .cdataSection, .text:
      let data = dom.data(of: node) ?? ""
      return writesTextLiterally(node, isScriptingEnabled) ? data : Self.escaped(data)
    case .comment:
      return "<!--\(dom.data(of: node) ?? "")-->"
    case .document, .documentFragment:
      return ""
    case .documentType:
      return "<!DOCTYPE \(dom.name(of: node) ?? "")>"
    case .element:
      return startTag(of: node)
    case .processingInstruction:
      return "<?\(dom.target(of: node) ?? "") \(dom.data(of: node) ?? "")?>"
    }
  }

  private func writesTextLiterally(_ text: NodeID, _ isScriptingEnabled: Bool) -> Bool {
    guard let parent = dom.parent(of: text) else { return false }
    if dom.isHTMLElement(parent, namedOneOf: Self.literalTextParents) { return true }
    return isScriptingEnabled && dom.isHTMLElement(parent, named: "noscript")
  }

  private func tagName(of element: NodeID) -> String {
    switch dom.namespaceURI(of: element) {
    case String.htmlNamespace, String.mathMLNamespace, String.svgNamespace:
      dom.localName(of: element) ?? ""
    default: dom.tagName(of: element) ?? ""
    }
  }

  private func startTag(of element: NodeID) -> String {
    var tag = "<" + tagName(of: element)
    for attribute in dom.attributes(of: element) {
      tag +=
        " \(Self.serializedName(of: attribute))=\"\(Self.escaped(attribute.value, inAttribute: true))\""
    }
    return tag + ">"
  }

  private static func serializedName(of attribute: Attribute) -> String {
    switch attribute.namespace {
    case nil: attribute.localName
    case String.xmlNamespace: "xml:\(attribute.localName)"
    case String.xmlnsNamespace where attribute.localName == "xmlns": "xmlns"
    case String.xmlnsNamespace: "xmlns:\(attribute.localName)"
    case String.xlinkNamespace: "xlink:\(attribute.localName)"
    default: attribute.qualifiedName
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#escapingString
  static func escaped(_ text: String, inAttribute: Bool = false) -> String {
    var result = ""
    result.reserveCapacity(text.utf8.count)
    for scalar in text.unicodeScalars {
      switch scalar {
      case "&": result += "&amp;"
      case "\u{A0}": result += "&nbsp;"
      case "<": result += "&lt;"
      case ">": result += "&gt;"
      case "\"" where inAttribute: result += "&quot;"
      default: result.unicodeScalars.append(scalar)
      }
    }
    return result
  }
}
