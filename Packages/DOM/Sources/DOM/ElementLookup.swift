import Infra

/// Finding elements among the descendants of a node. Each lookup returns the
/// matches as they are right now, in tree order; the live collections scripts
/// see are built on these by the bindings.
extension DOMTree {
  /// The first element, in tree order, among the descendants of `root` whose ID
  /// is `id`, as `getElementById()` returns it.
  ///
  /// It reads an index of IDs rather than walking the tree, so its cost
  /// depends on how many elements share `id`, not on the size of the tree.
  ///
  /// https://dom.spec.whatwg.org/#get-an-element-by-id
  public func element(withID id: String, in root: NodeID) -> NodeID? {
    guard !id.isEmpty else { return nil }
    return indexedElement(withID: id, in: root)
  }

  /// The elements among the descendants of `root` that
  /// `getElementsByTagName(qualifiedName)` lists: all of them for `*`;
  /// otherwise those whose qualified name is `qualifiedName`, where in an HTML
  /// document HTML elements are matched against `qualifiedName` in ASCII
  /// lowercase.
  ///
  /// https://dom.spec.whatwg.org/#concept-getelementsbytagname
  public func elements(withTagName qualifiedName: String, in root: NodeID) -> [NodeID] {
    if qualifiedName == "*" { return descendantElements(of: root) { _ in true } }
    guard isHTMLDocument(nodeDocument(of: root)) else {
      return descendantElements(of: root) { $0.qualifiedName == qualifiedName }
    }
    let lowercased = qualifiedName.asciiLowercased()
    return descendantElements(of: root) { element in
      element.qualifiedName == (element.namespace == Namespace.html ? lowercased : qualifiedName)
    }
  }

  /// The elements among the descendants of `root` that
  /// `getElementsByTagNameNS(namespace, localName)` lists. `*` for either
  /// argument matches anything.
  ///
  /// https://dom.spec.whatwg.org/#concept-getelementsbytagnamens
  public func elements(
    withLocalName localName: String,
    namespace: String?,
    in root: NodeID
  ) -> [NodeID] {
    let namespace = namespace == "" ? nil : namespace
    return descendantElements(of: root) { element in
      (namespace == "*" || element.namespace == namespace)
        && (localName == "*" || element.localName == localName)
    }
  }

  /// The elements among the descendants of `root` that
  /// `getElementsByClassName(classNames)` lists: those whose classes include
  /// every token of `classNames`, which is split on ASCII whitespace. None when
  /// `classNames` has no tokens. In a quirks mode document, classes are
  /// compared ASCII case-insensitively.
  ///
  /// https://dom.spec.whatwg.org/#concept-getelementsbyclassname
  public func elements(withClassNames classNames: String, in root: NodeID) -> [NodeID] {
    var wanted = Self.parseOrderedSet(classNames)
    guard !wanted.isEmpty else { return [] }
    let ignoresCase = mode(of: nodeDocument(of: root)) == .quirks
    if ignoresCase { wanted = wanted.map { $0.asciiLowercased() } }
    var matches: [NodeID] = []
    let rootRow = checkedRow(of: root)
    var link = followingLink(rootRow, within: rootRow)
    while link != NodeID.noRow {
      let node = self.node(atRow: link)
      if rows[Int(link)].kind == .element {
        var classes = self.classNames(of: node)
        if ignoresCase { classes = classes.map { $0.asciiLowercased() } }
        if wanted.allSatisfy(classes.contains) { matches.append(node) }
      }
      link = followingLink(link, within: rootRow)
    }
    return matches
  }

  private func descendantElements(
    of root: NodeID,
    where matches: (ElementRecord) -> Bool
  ) -> [NodeID] {
    var elements: [NodeID] = []
    let rootRow = checkedRow(of: root)
    var link = followingLink(rootRow, within: rootRow)
    while link != NodeID.noRow {
      let row = rows[Int(link)]
      if row.kind == .element, matches(self.elements[Int(row.payload)]) {
        elements.append(node(atRow: link))
      }
      link = followingLink(link, within: rootRow)
    }
    return elements
  }
}
