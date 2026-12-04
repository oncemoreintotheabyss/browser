import DOM

/// Writing a tree in the format of the html5lib tree-construction tests' `#document`
/// section: one node per line, each line starting with `| ` and two spaces per level of
/// depth. The format is described in `html/syntax/parsing/resources/README.md` of
/// web-platform-tests.
extension DocumentTree {
  /// The descendants of `node` (not `node` itself), one per line, without a final newline.
  /// A `template` element's contents are written under a `content` line.
  public func html5libFormat(of node: NodeID) -> String {
    var lines: [String] = []
    // An explicit stack instead of recursion: markup can nest deeper than the call stack.
    var pending = dom.children(of: node).reversed().map { (node: $0, depth: 0) }
    while let (current, depth) = pending.popLast() {
      let indent = "| " + String(repeating: "  ", count: depth)
      lines.append(indent + html5libLine(for: current))
      var children = dom.children(of: current).map { (node: $0, depth: depth + 1) }
      if dom.kind(of: current) == .element {
        for attribute in html5libAttributes(of: current) {
          lines.append("\(indent)  \(attribute)")
        }
      }
      if let contents = templateContents(of: current) {
        lines.append("\(indent)  content")
        let contentsChildren = dom.children(of: contents).map { (node: $0, depth: depth + 2) }
        children = contentsChildren + children
      }
      pending.append(contentsOf: children.reversed())
    }
    return lines.joined(separator: "\n")
  }

  private func html5libLine(for node: NodeID) -> String {
    switch dom.kind(of: node) {
    case .cdataSection, .text:
      return "\"\(dom.data(of: node) ?? "")\""
    case .comment:
      return "<!-- \(dom.data(of: node) ?? "") -->"
    case .document, .documentFragment:
      return ""
    case .documentType:
      return html5libDoctype(node)
    case .element:
      return "<\(html5libTagName(of: node))>"
    case .processingInstruction:
      return "<?\(dom.target(of: node) ?? "") \(dom.data(of: node) ?? "")?>"
    }
  }

  private func html5libDoctype(_ node: NodeID) -> String {
    let name = dom.name(of: node) ?? ""
    let publicID = dom.publicID(of: node) ?? ""
    let systemID = dom.systemID(of: node) ?? ""
    guard !publicID.isEmpty || !systemID.isEmpty else { return "<!DOCTYPE \(name)>" }
    return "<!DOCTYPE \(name) \"\(publicID)\" \"\(systemID)\">"
  }

  private func html5libTagName(of element: NodeID) -> String {
    let localName = dom.localName(of: element) ?? ""
    switch dom.namespaceURI(of: element) {
    case Namespace.mathML: return "math \(localName)"
    case Namespace.svg: return "svg \(localName)"
    default: return localName
    }
  }

  /// `name="value"` for each attribute, sorted by name in UTF-16 code unit order. A
  /// namespaced attribute is named by its namespace's prefix and its local name: `xlink href`.
  private func html5libAttributes(of element: NodeID) -> [String] {
    let named = dom.attributes(of: element).map { attribute in
      (name: html5libAttributeName(attribute), value: attribute.value)
    }
    let sorted = named.sorted {
      Array($0.name.utf16).lexicographicallyPrecedes(Array($1.name.utf16))
    }
    return sorted.map { "\($0.name)=\"\($0.value)\"" }
  }

  private func html5libAttributeName(_ attribute: Attribute) -> String {
    switch attribute.namespace {
    case Namespace.xlink: "xlink \(attribute.localName)"
    case Namespace.xml: "xml \(attribute.localName)"
    case Namespace.xmlns: "xmlns \(attribute.localName)"
    default: attribute.localName
    }
  }
}
