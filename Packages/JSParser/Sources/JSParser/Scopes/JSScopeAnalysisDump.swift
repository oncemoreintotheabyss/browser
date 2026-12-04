extension JSScopeAnalysis {
  /// The analysis as indented text, for tests and for reading: the scope tree with each scope's
  /// bindings, then every reference in source order. `tree` is the tree it was made from.
  ///
  /// A scope line is its kind, the source range of the node that opens it, and its flags. A binding
  /// line is its kind, name, the offset of its declaring node (or `implicit`), and its flags. A
  /// reference line is its name, offset, and access, then `->` and its binding, or `free`.
  public func dump(tree: JSSyntaxTree) -> String {
    var children: [[JSScopeID]] = Array(repeating: [], count: scopes.count)
    for (index, scope) in scopes.enumerated() {
      if let parent = scope.parent {
        children[Int(parent.index)].append(JSScopeID(index: UInt32(index)))
      }
    }
    var output = ""
    if !scopes.isEmpty {
      writeScope(rootScope, children: children, depth: 0, tree: tree, into: &output)
    }
    output += "references:\n"
    let referencesInSourceOrder = references.sorted {
      tree[$0.node].range.start < tree[$1.node].range.start
    }
    for reference in referencesInSourceOrder {
      output += "  " + describe(reference, tree: tree) + "\n"
    }
    return output
  }

  private func writeScope(
    _ scopeID: JSScopeID, children: [[JSScopeID]], depth: Int, tree: JSSyntaxTree,
    into output: inout String
  ) {
    let scope = self[scopeID]
    let indent = String(repeating: "  ", count: depth)
    let range = tree[scope.node].range
    output += "\(indent)\(scope.kind.rawValue) [\(range.start)..<\(range.end)] \(scope.flags)\n"
    for bindingID in scope.bindings {
      output += "\(indent)  - \(describe(bindingID, tree: tree))"
      if let variable = self[bindingID].annexBVariable {
        output += " annexB -> \(describe(variable, tree: tree))"
      }
      output += "\n"
    }
    for child in children[Int(scopeID.index)] {
      writeScope(child, children: children, depth: depth + 1, tree: tree, into: &output)
    }
  }

  private func describe(_ bindingID: JSBindingID, tree: JSSyntaxTree) -> String {
    let binding = self[bindingID]
    let location = binding.node.map { "@\(tree[$0].range.start)" } ?? "implicit"
    let name = (binding.kind == .privateName ? "#" : "") + tree.name(binding.name)
    return "\(binding.kind.rawValue) \(name) \(location) \(binding.flags)"
  }

  private func describe(_ reference: JSReference, tree: JSSyntaxTree) -> String {
    var name = ""
    switch tree[reference.node].kind {
    case .identifier(let nameID): name = tree.name(nameID)
    case .privateName(let nameID): name = "#" + tree.name(nameID)
    default: break
    }
    var line = "\(name) @\(tree[reference.node].range.start) \(reference.access.rawValue) -> "
    if let bindingID = reference.binding {
      let binding = self[bindingID]
      let location = binding.node.map { "@\(tree[$0].range.start)" } ?? "implicit"
      line += "\(binding.kind.rawValue) \(location)"
    } else {
      line += "free"
    }
    if reference.isDynamic { line += " dynamic" }
    return line
  }
}
