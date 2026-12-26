import DOM

extension Page {
  /// The IDs in the page that links in `root` lead to.
  func linkTargets(in root: NodeID) -> Set<String> {
    let addresses = tree.dom.descendants(of: root)
      .filter { tree.dom.isElement($0, namedOneOf: ["a"]) }
      .compactMap { tree.dom.attribute("href", of: $0) }
    return Set(addresses.filter { $0.hasPrefix("#") }.map { String($0.dropFirst()) })
  }

  /// Whether `element` is one of `targets`.
  func isTarget(_ element: NodeID, of targets: Set<String>) -> Bool {
    ["id", "name"].contains { name in
      tree.dom.attribute(name, of: element).map(targets.contains) ?? false
    }
  }
}
