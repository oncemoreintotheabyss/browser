/// What the HTML standard adds to the node tree for the `template` element:
/// every HTML `template` has a document fragment, its template contents, that
/// is not its child and belongs to another document, so that what a template
/// holds is inert.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#the-template-element
extension DOMTree {
  /// The template contents of the HTML `template` element `template`: a
  /// document fragment whose host is the template. Nil for any other node.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-contents
  public func templateContents(of template: NodeID) -> NodeID? {
    templateContentsByTemplate[template.row].map { NodeID(row: $0) }
  }

  /// The host of the document fragment `fragment`: the `template` whose
  /// template contents it is. Nil for every other node.
  ///
  /// https://dom.spec.whatwg.org/#concept-documentfragment-host
  public func host(of fragment: NodeID) -> NodeID? {
    hostsByFragment[fragment.row].map { NodeID(row: $0) }
  }

  /// Gives a new element its template contents when it is an HTML `template`.
  /// Every way of creating an element ends here.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-contents
  mutating func establishTemplateContents(of element: NodeID) {
    let row = rows[Int(element.row)]
    let record = elements[Int(row.payload)]
    guard record.localName == "template", record.namespace == Namespace.html else { return }
    let owner = appropriateTemplateContentsOwnerDocument(of: NodeID(row: row.document))
    let contents = addNode(kind: .documentFragment, document: owner)
    templateContentsByTemplate[element.row] = contents.row
    hostsByFragment[contents.row] = element.row
  }

  /// The document that owns the template contents of the templates in
  /// `document`: an inert document made for it the first time it is needed,
  /// or `document` itself when it is such an inert document.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#appropriate-template-contents-owner-document
  mutating func appropriateTemplateContentsOwnerDocument(of document: NodeID) -> NodeID {
    let payload = Int(rows[Int(document.row)].payload)
    let record = documents[payload]
    if record.isInertTemplateDocument { return document }
    if let inert = NodeID(link: record.inertTemplateDocument) { return inert }
    let inert = createDocument(language: record.language)
    documents[Int(rows[Int(inert.row)].payload)].isInertTemplateDocument = true
    documents[payload].inertTemplateDocument = inert.row
    return inert
  }

  /// Whether `ancestor` is an inclusive ancestor of `node`, or of the host of
  /// the root of `node`, and so on across template contents.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-host-including-inclusive-ancestor
  func isHostIncludingInclusiveAncestor(_ ancestor: NodeID, of node: NodeID) -> Bool {
    if isInclusiveAncestor(ancestor, of: node) { return true }
    // A node with neither children nor template contents can only be its own
    // inclusive ancestor, which the line above has ruled out.
    guard hasChildren(ancestor) || templateContentsByTemplate[ancestor.row] != nil else {
      return false
    }
    var current = node
    while let host = host(of: root(of: current)) {
      if isInclusiveAncestor(ancestor, of: host) { return true }
      current = host
    }
    return false
  }
}
