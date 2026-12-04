/// Which of a parent's children "ensure pre-insert validity" should look past:
/// the standard's `childrenToExclude`. Callers only ever pass nothing, the one
/// child about to be replaced, or every child.
enum ChildExclusion {
  case none
  case one(NodeID)
  case all

  func contains(_ child: NodeID) -> Bool {
    switch self {
    case .all: true
    case .none: false
    case .one(let excluded): excluded == child
    }
  }
}

extension DOMTree {
  /// Ensures pre-insert validity of `node` into `parent` before `child`.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-ensure-pre-insertion-validity
  func ensurePreInsertValidity(
    of node: NodeID,
    into parent: NodeID,
    before child: NodeID?,
    excluding exclusion: ChildExclusion = .none
  ) throws(DOMError) {
    let parentKind = kind(of: parent)
    guard parentKind == .document || parentKind == .documentFragment || parentKind == .element
    else { throw .hierarchyRequest }
    guard !isHostIncludingInclusiveAncestor(node, of: parent) else { throw .hierarchyRequest }
    if let child, self.parent(of: child) != parent { throw .notFound }
    let nodeKind = kind(of: node)
    guard nodeKind != .document else { throw .hierarchyRequest }
    guard parentKind == .document else {
      if nodeKind == .documentType { throw .hierarchyRequest }
      return
    }
    try ensureDocumentAccepts(node, into: parent, before: child, excluding: exclusion)
  }

  /// The steps of "ensure pre-insert validity" that apply when the parent is a
  /// document: at most one doctype, then at most one element, and no text.
  private func ensureDocumentAccepts(
    _ node: NodeID,
    into parent: NodeID,
    before child: NodeID?,
    excluding exclusion: ChildExclusion
  ) throws(DOMError) {
    switch kind(of: node) {
    case .cdataSection, .document, .text:
      throw .hierarchyRequest
    case .comment, .processingInstruction:
      return
    case .documentFragment:
      let elementCount = children(of: node).count { kind(of: $0) == .element }
      let hasText = children(of: node).contains { kind(of: $0).isText }
      if elementCount > 1 || hasText { throw .hierarchyRequest }
      if elementCount == 0 { return }
      try ensureDocumentAcceptsElement(parent, before: child, excluding: exclusion)
    case .element:
      try ensureDocumentAcceptsElement(parent, before: child, excluding: exclusion)
    case .documentType:
      try ensureDocumentAcceptsDoctype(parent, before: child, excluding: exclusion)
    }
  }

  /// The check for inserting an element, or a fragment holding one, into a
  /// document: there is no other element, and no doctype would follow it.
  private func ensureDocumentAcceptsElement(
    _ document: NodeID,
    before child: NodeID?,
    excluding exclusion: ChildExclusion
  ) throws(DOMError) {
    if hasChild(of: document, ofKind: .element, excluding: exclusion) {
      throw .hierarchyRequest
    }
    guard let child else { return }
    if kind(of: child) == .documentType, !exclusion.contains(child) { throw .hierarchyRequest }
    var following = nextSibling(of: child)
    while let sibling = following {
      if kind(of: sibling) == .documentType { throw .hierarchyRequest }
      following = nextSibling(of: sibling)
    }
  }

  /// The check for inserting a doctype into a document: there is no other
  /// doctype, and no element would precede it.
  private func ensureDocumentAcceptsDoctype(
    _ document: NodeID,
    before child: NodeID?,
    excluding exclusion: ChildExclusion
  ) throws(DOMError) {
    if hasChild(of: document, ofKind: .documentType, excluding: exclusion) {
      throw .hierarchyRequest
    }
    guard let child else {
      if hasChild(of: document, ofKind: .element, excluding: exclusion) {
        throw .hierarchyRequest
      }
      return
    }
    var preceding = previousSibling(of: child)
    while let sibling = preceding {
      if kind(of: sibling) == .element { throw .hierarchyRequest }
      preceding = previousSibling(of: sibling)
    }
  }

  private func hasChild(
    of parent: NodeID,
    ofKind kind: NodeKind,
    excluding exclusion: ChildExclusion
  ) -> Bool {
    var next = firstChild(of: parent)
    while let child = next {
      if self.kind(of: child) == kind, !exclusion.contains(child) { return true }
      next = nextSibling(of: child)
    }
    return false
  }

  /// Whether `ancestor` is `node` or one of its ancestors.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-inclusive-ancestor
  func isInclusiveAncestor(_ ancestor: NodeID, of node: NodeID) -> Bool {
    if ancestor == node { return true }
    // A node without children is nobody's ancestor. This keeps appending a
    // freshly created node, which is what a parser does, from walking up the
    // whole tree.
    guard hasChildren(ancestor) else { return false }
    var link = rows[Int(node.row)].parent
    while link != NodeID.noRow {
      if link == ancestor.row { return true }
      link = rows[Int(link)].parent
    }
    return false
  }
}
