import HTMLParser

/// Writes a recorded tree in the format of the html5lib tree-construction tests' `#document`
/// section, described in `Suites/wpt/html/syntax/parsing/resources/README.md`.
enum HTML5LibTreeSerializer {
  /// The children of `root`, one node per line.
  static func serialize(_ root: RecordedNode) -> String {
    var lines: [String] = []
    for child in root.children {
      append(child, depth: 0, to: &lines)
    }
    return lines.joined(separator: "\n")
  }

  private static func append(_ node: RecordedNode, depth: Int, to lines: inout [String]) {
    let indent = "| " + String(repeating: "  ", count: depth)
    switch node.kind {
    case .comment(let data):
      lines.append("\(indent)<!-- \(data) -->")
    case .document, .templateContents:
      break
    case .documentType(let name, let publicIdentifier, let systemIdentifier):
      let hasIdentifiers = !publicIdentifier.isEmpty || !systemIdentifier.isEmpty
      let identifiers = hasIdentifiers ? " \"\(publicIdentifier)\" \"\(systemIdentifier)\"" : ""
      lines.append("\(indent)<!DOCTYPE \(name)\(identifiers)>")
    case .element(let description):
      lines.append("\(indent)<\(tagName(of: description))>")
      for attribute in sorted(description.attributes) {
        lines.append("\(indent)  \(attribute.name)=\"\(attribute.value)\"")
      }
      if let contents = node.templateContents {
        lines.append("\(indent)  content")
        for child in contents.children {
          append(child, depth: depth + 2, to: &lines)
        }
      }
    case .processingInstruction(let target, let data):
      lines.append("\(indent)<?\(target) \(data)?>")
    case .text(let data):
      lines.append("\(indent)\"\(data)\"")
    }
    for child in node.children {
      append(child, depth: depth + 1, to: &lines)
    }
  }

  private static func tagName(of description: HTMLElementDescription) -> String {
    switch description.namespace {
    case .html: description.localName
    case .mathML: "math \(description.localName)"
    case .svg: "svg \(description.localName)"
    }
  }

  /// The attributes' names as the format writes them, sorted by UTF-16 code unit.
  private static func sorted(_ attributes: [HTMLTreeAttribute]) -> [(name: String, value: String)] {
    let named = attributes.map { (name: name(of: $0), value: $0.value) }
    return named.sorted { Array($0.name.utf16).lexicographicallyPrecedes(Array($1.name.utf16)) }
  }

  private static func name(of attribute: HTMLTreeAttribute) -> String {
    switch attribute.namespace {
    case .xlink: "xlink \(attribute.localName)"
    case .xml: "xml \(attribute.localName)"
    case .xmlns: "xmlns \(attribute.localName)"
    case nil: attribute.localName
    }
  }
}
