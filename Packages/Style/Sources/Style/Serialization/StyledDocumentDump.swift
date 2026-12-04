import DOM
import StyleOutput

extension StyledDocument {
  /// The styled tree as readable text: each element by its name, ID, and
  /// classes, with every property whose computed value is not the initial
  /// one, then its children indented; each text node in quotes.
  ///
  /// - Parameter dom: The tree the document was styled from, for element
  ///   names.
  public func dump(dom: DOMTree) -> String {
    guard let root = tree.root else { return "" }
    var output = ""
    var stack: [(node: StyledNodeID, depth: Int)] = [(root, 0)]
    while let (node, depth) = stack.popLast() {
      let indent = String(repeating: "  ", count: depth)
      if let text = tree.text(of: node) {
        output += indent + Self.quoted(text) + "\n"
        continue
      }
      output += indent + label(of: node, dom: dom) + "\n"
      for (name, value) in ComputedValueSerialization.changedProperties(of: tree.style(of: node)) {
        output += indent + "  " + name + ": " + value + ";\n"
      }
      for child in tree.children(of: node).reversed() {
        stack.append((child, depth + 1))
      }
    }
    return output
  }

  /// `p#intro.lead.wide`, or `p::before` for a pseudo-element.
  private func label(of node: StyledNodeID, dom: DOMTree) -> String {
    let element = self.node(for: node)
    var label = dom.localName(of: element) ?? "?"
    if let id = dom.id(of: element), !id.isEmpty { label += "#" + id }
    if let classes = dom.attribute(localName: "class", namespace: nil, of: element) {
      for name in classes.split(whereSeparator: \.isWhitespace) { label += "." + name }
    }
    if let pseudoElement = tree.origin(of: node).pseudoElement {
      label += "::" + pseudoElement.rawValue
    }
    return label
  }

  /// Text in double quotes, with line breaks, tabs, quotes, and
  /// backslashes escaped, so white space can be seen.
  private static func quoted(_ text: String) -> String {
    var result = "\""
    for character in text {
      switch character {
      case "\n": result += "\\n"
      case "\t": result += "\\t"
      case "\"": result += "\\\""
      case "\\": result += "\\\\"
      default: result.append(character)
      }
    }
    return result + "\""
  }
}
