import DOM
import Infra

/// Native functions that read the tree's shape: which node is where, and what kind it is.
///
/// https://dom.spec.whatwg.org/#interface-node
extension DOMBindings {
  func installTreeFunctions() {
    define("document") { [unowned self] _ in .node(self.host.document) }
    define("interfaceName") { [unowned self] arguments in
      .string(arguments.node(0).map { self.interfaceName(of: $0) })
    }
    define("nodeType") { [unowned self] arguments in
      .number(arguments.node(0).map { Self.nodeType(of: self.host.tree.dom.kind(of: $0)) } ?? 0)
    }
    define("nodeName") { [unowned self] arguments in
      .string(arguments.node(0).map(self.host.tree.dom.nodeName))
    }
    define("isQuirksMode") { [unowned self] arguments in
      .boolean(arguments.node(0).flatMap(self.host.tree.dom.mode) == .quirks)
    }
    define("templateContents") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.templateContents))
    }
    // A document fragment's host: the template whose contents it is, or null.
    define("fragmentHost") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.host))
    }
    define("nodeDocument") { [unowned self] arguments in
      .node(arguments.node(0).map { self.host.tree.dom.nodeDocument(of: $0) })
    }
    define("parent") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.parent))
    }
    define("firstChild") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.firstChild))
    }
    define("lastChild") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.lastChild))
    }
    define("previousSibling") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.previousSibling))
    }
    define("nextSibling") { [unowned self] arguments in
      .node(arguments.node(0).flatMap(self.host.tree.dom.nextSibling))
    }
    define("children") { [unowned self] arguments in
      .nodes(arguments.node(0).map(self.host.tree.dom.children) ?? [])
    }
    define("contains") { [unowned self] arguments in
      guard let node = arguments.node(0), let other = arguments.node(1) else {
        return .boolean(false)
      }
      return .boolean(self.host.tree.dom.contains(other, within: node))
    }
    define("isConnected") { [unowned self] arguments in
      .boolean(arguments.node(0).map(self.host.tree.dom.isConnected) ?? false)
    }
    installTextFunctions()
  }

  private func installTextFunctions() {
    define("textContent") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.textContent))
    }
    define("setTextContent") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .nothing }
      self.host.tree.dom.setTextContent(arguments.optionalString(1) ?? "", of: node)
      self.treeDidChange()
      return .nothing
    }
    define("data") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.data))
    }
    define("setData") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .nothing }
      self.host.tree.dom.setData(arguments.string(1), of: node)
      return .nothing
    }
  }

  /// The interface a node's wrapper is made from. Every HTML element is an `HTMLElement`
  /// until the element interfaces exist.
  func interfaceName(of node: NodeID) -> String {
    let dom = host.tree.dom
    switch dom.kind(of: node) {
    case .cdataSection: return "CDATASection"
    case .comment: return "Comment"
    case .document: return "Document"
    case .documentFragment: return "DocumentFragment"
    case .documentType: return "DocumentType"
    case .processingInstruction: return "ProcessingInstruction"
    case .text: return "Text"
    case .element:
      switch dom.namespaceURI(of: node) {
      case .htmlNamespace?: return htmlInterfaceName(of: dom.localName(of: node))
      case .mathMLNamespace?: return "MathMLElement"
      case .svgNamespace?: return "SVGElement"
      default: return "Element"
      }
    }
  }

  /// The interface of an HTML element with this local name.
  private func htmlInterfaceName(of localName: String?) -> String {
    switch localName {
    case "a":
      return "HTMLAnchorElement"
    case "area":
      return "HTMLAreaElement"
    case "audio":
      return "HTMLAudioElement"
    case "base":
      return "HTMLBaseElement"
    case "body":
      return "HTMLBodyElement"
    case "button":
      return "HTMLButtonElement"
    case "canvas":
      return "HTMLCanvasElement"
    case "datalist":
      return "HTMLDataListElement"
    case "form":
      return "HTMLFormElement"
    case "frameset":
      return "HTMLFrameSetElement"
    case "iframe":
      childWindows.mayHaveFrames = true
      return "HTMLIFrameElement"
    case "img":
      return "HTMLImageElement"
    case "input":
      return "HTMLInputElement"
    case "link":
      noteLinkElement()
      return "HTMLLinkElement"
    case "optgroup":
      return "HTMLOptGroupElement"
    case "option":
      return "HTMLOptionElement"
    case "script":
      noteScriptElement()
      return "HTMLScriptElement"
    case "select":
      return "HTMLSelectElement"
    case "template":
      return "HTMLTemplateElement"
    case "textarea":
      return "HTMLTextAreaElement"
    case "video":
      return "HTMLVideoElement"
    default:
      return "HTMLElement"
    }
  }

  /// https://dom.spec.whatwg.org/#dom-node-nodetype
  static func nodeType(of kind: NodeKind) -> Int {
    switch kind {
    case .cdataSection: 4
    case .comment: 8
    case .document: 9
    case .documentFragment: 11
    case .documentType: 10
    case .element: 1
    case .processingInstruction: 7
    case .text: 3
    }
  }
}
