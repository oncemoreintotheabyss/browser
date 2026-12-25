import DOM
import ScriptEngineInterface

/// Native functions that read what a document and a doctype keep beside the tree: a
/// document's URL, encoding, and content type, and a doctype's public and system IDs.
///
/// https://dom.spec.whatwg.org/#interface-document
/// https://dom.spec.whatwg.org/#interface-documenttype
extension DOMBindings {
  func installDocumentPropertyFunctions() {
    define("nodeURL") { [unowned self] arguments in
      .string(arguments.node(0).map(self.host.tree.dom.url))
    }
    define("encodingName") { [unowned self] arguments in
      .string(arguments.node(0).map(self.host.tree.dom.encodingName))
    }
    define("contentType") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.contentType))
    }
    define("publicID") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.publicID))
    }
    define("systemID") { [unowned self] arguments in
      .string(arguments.node(0).flatMap(self.host.tree.dom.systemID))
    }
    // The base URL of the node's node document, as `baseURL(of:in:)` gives it.
    define("nodeBaseURL") { [unowned self] arguments in
      let dom = self.host.tree.dom
      return .string(arguments.node(0).map { Self.baseURL(of: dom.nodeDocument(of: $0), in: dom) })
    }
    define("effectiveDomain") { [unowned self] arguments in
      .string(arguments.node(0).map(self.effectiveDomain) ?? "")
    }
  }

  /// The effective domain of `node`'s node document's origin, serialized: its domain when
  /// `document.domain` set one, and its host otherwise; empty for an opaque origin, or when
  /// the host has no URL parser to read the host with.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#concept-origin-effective-domain
  private func effectiveDomain(of node: NodeID) -> String {
    let dom = host.tree.dom
    guard case .tuple(let serialization) = dom.origin(of: node) else { return "" }
    if let domain = dom.domain(of: node) { return domain }
    return host.urls?.parse(serialization, base: nil)?[.hostname] ?? ""
  }
}
