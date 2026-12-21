import DOM
import DocumentParser
import Infra

/// Writes a tree as an indented outline, one node per line, two spaces per level: elements
/// as start tags with their attributes in order, text in quotes with escapes so it stays on
/// one line, and a `template`'s contents under `#content`. An element outside the HTML
/// namespace is prefixed with it: `<svg:circle>`.
struct TreeOutline {
  let tree: DocumentTree

  /// The descendants of `node`, indented one level per depth starting at `depth`.
  func lines(under node: NodeID, depth: Int = 0) -> [String] {
    var lines: [String] = []
    var pending = tree.dom.children(of: node).reversed().map { (node: $0, depth: depth) }
    while let (current, currentDepth) = pending.popLast() {
      lines.append(String(repeating: "  ", count: currentDepth) + line(for: current))
      var children = tree.dom.children(of: current).map { (node: $0, depth: currentDepth + 1) }
      if let contents = tree.templateContents(of: current) {
        let indent = String(repeating: "  ", count: currentDepth + 1)
        lines.append(indent + "#content")
        let contentsChildren = tree.dom.children(of: contents).map {
          (node: $0, depth: currentDepth + 2)
        }
        children = contentsChildren + children
      }
      pending.append(contentsOf: children.reversed())
    }
    return lines
  }

  func line(for node: NodeID) -> String {
    let dom = tree.dom
    switch dom.kind(of: node) {
    case .cdataSection, .text:
      return quoted(dom.data(of: node) ?? "")
    case .comment:
      return "<!--\(dom.data(of: node) ?? "")-->"
    case .document:
      return "#document"
    case .documentFragment:
      return "#document-fragment"
    case .documentType:
      return doctype(node)
    case .element:
      return startTag(node)
    case .processingInstruction:
      return "<?\(dom.target(of: node) ?? "") \(dom.data(of: node) ?? "")?>"
    }
  }

  private func startTag(_ element: NodeID) -> String {
    let dom = tree.dom
    let localName = dom.localName(of: element) ?? ""
    let name: String
    switch dom.namespaceURI(of: element) {
    case String.htmlNamespace: name = localName
    case String.mathMLNamespace: name = "math:\(localName)"
    case String.svgNamespace: name = "svg:\(localName)"
    default: name = dom.tagName(of: element) ?? localName
    }
    let attributes = dom.attributes(of: element).map {
      " \($0.qualifiedName)=\"\(escapedAttributeValue($0.value))\""
    }
    return "<\(name)\(attributes.joined())>"
  }

  private func doctype(_ node: NodeID) -> String {
    let dom = tree.dom
    var text = "<!DOCTYPE \(dom.name(of: node) ?? "")"
    let publicID = dom.publicID(of: node) ?? ""
    let systemID = dom.systemID(of: node) ?? ""
    if !publicID.isEmpty { text += " PUBLIC \"\(publicID)\"" }
    if !systemID.isEmpty {
      text += publicID.isEmpty ? " SYSTEM \"\(systemID)\"" : " \"\(systemID)\""
    }
    return text + ">"
  }

  /// Text in double quotes, with backslash escapes for the quote, the backslash, and the
  /// control characters that would break the line.
  private func quoted(_ text: String) -> String {
    var result = "\""
    for scalar in text.unicodeScalars {
      switch scalar {
      case "\"": result += "\\\""
      case "\\": result += "\\\\"
      case "\n": result += "\\n"
      case "\r": result += "\\r"
      case "\t": result += "\\t"
      default: result.unicodeScalars.append(scalar)
      }
    }
    return result + "\""
  }

  private func escapedAttributeValue(_ value: String) -> String {
    var result = ""
    for character in value {
      switch character {
      case "&": result += "&amp;"
      case "\"": result += "&quot;"
      default: result.append(character)
      }
    }
    return result
  }
}
