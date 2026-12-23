extension JSSyntaxTree {
  /// The tree as indented text, one node per line: the same tree always gives the same text.
  ///
  /// Each line is the node's kind, its source range, and its plain values; its children follow, one
  /// level deeper, each after the name of the field that holds it. The text is for tests and for
  /// reading, not for parsing back.
  public func dump() -> String {
    var dumper = JSSyntaxTreeDumper(tree: self)
    dumper.write(root, label: nil, depth: 0)
    return dumper.output
  }
}

/// Writes a `JSSyntaxTree` as text. It reads each node's fields by reflection, so a new node kind
/// needs no code here.
struct JSSyntaxTreeDumper {
  let tree: JSSyntaxTree

  var output = ""

  /// The fields of a node that are nodes or lists, waiting to be written under its header line.
  private enum Child {
    case list(label: String, list: JSNodeList)
    case node(label: String, nodeID: JSNodeID)
  }

  mutating func write(_ nodeID: JSNodeID, label: String?, depth: Int) {
    let node = tree[nodeID]
    let mirror = Mirror(reflecting: node.kind)
    var header = String(repeating: "  ", count: depth)
    if let label { header += label + ": " }
    var children: [Child] = []
    if let payload = mirror.children.first {
      header += payload.label ?? "unknown"
      header += " [\(node.range.start)..<\(node.range.end)]"
      collect(payload.value, label: nil, into: &children, header: &header)
    } else {
      header += "\(node.kind) [\(node.range.start)..<\(node.range.end)]"
    }
    output += header + "\n"
    let decorators = tree.decorators(of: nodeID)
    if !decorators.isEmpty {
      children.insert(.list(label: "decorators", list: decorators), at: 0)
    }
    for child in children {
      write(child, depth: depth + 1)
    }
  }

  private mutating func write(_ child: Child, depth: Int) {
    switch child {
    case .list(let label, let list):
      let indent = String(repeating: "  ", count: depth)
      output += indent + label + (list.isEmpty ? ": []\n" : ":\n")
      for nodeID in tree[list] {
        write(nodeID, label: nil, depth: depth + 1)
      }
    case .node(let label, let nodeID):
      write(nodeID, label: label, depth: depth)
    }
  }

  /// Sorts one field into a child or a ` label=value` on the header line.
  private func collect(
    _ value: Any, label: String?, into children: inout [Child], header: inout String
  ) {
    let name = label ?? "value"
    switch value {
    case let nodeID as JSNodeID:
      children.append(.node(label: name, nodeID: nodeID))
    case let list as JSNodeList:
      children.append(.list(label: name, list: list))
    case let nameID as JSNameID:
      header += " \(name)=\(tree.name(nameID))"
    case let stringID as JSStringID:
      header += " \(name)=\(Self.quoted(tree.string(stringID)))"
    case let text as any CustomStringConvertible:
      header += " \(name)=\(text.description)"
    case let raw as any RawRepresentable:
      header += " \(name)=\(raw.rawValue)"
    default:
      collectCompound(value, label: label, into: &children, header: &header)
    }
  }

  /// A tuple or struct is flattened into its fields; an empty optional is left out; anything else is
  /// written the way Swift describes it.
  private func collectCompound(
    _ value: Any, label: String?, into children: inout [Child], header: inout String
  ) {
    let mirror = Mirror(reflecting: value)
    switch mirror.displayStyle {
    case .optional:
      if label.map(tree.isStringField) == true { header += " \(label ?? "")=nil" }
    case .struct, .tuple:
      for field in mirror.children {
        collect(field.value, label: field.label, into: &children, header: &header)
      }
    default:
      header += " \(label ?? "value")=\(value)"
    }
  }

  /// A string as a double-quoted literal, with everything outside printable ASCII as `\uXXXX`.
  static func quoted(_ codeUnits: [UInt16]) -> String {
    var text = "\""
    for codeUnit in codeUnits {
      switch codeUnit {
      case 0x22: text += "\\\""
      case 0x5C: text += "\\\\"
      case 0x20...0x7E: text.unicodeScalars.append(Unicode.Scalar(UInt8(codeUnit)))
      default:
        let digits = String(codeUnit, radix: 16, uppercase: true)
        text += "\\u" + String(repeating: "0", count: 4 - digits.count) + digits
      }
    }
    return text + "\""
  }
}

extension JSSyntaxTree {
  /// The one optional field that is not a node: a template element's cooked value.
  fileprivate func isStringField(_ label: String) -> Bool { label == "cooked" }
}
