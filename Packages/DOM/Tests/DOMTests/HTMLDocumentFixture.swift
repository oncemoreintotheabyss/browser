import DOM

/// What `document.implementation.createHTMLDocument("title")` gives a
/// web-platform-test: a doctype, and `html` holding `head` (holding `title`)
/// and `body`.
///
/// It holds only the names of the nodes. The tree stays with the test, in one
/// stored property, so that mutating it never copies it.
///
/// https://dom.spec.whatwg.org/#dom-domimplementation-createhtmldocument
struct HTMLDocumentFixture {
  let document: NodeID
  let doctype: NodeID
  let documentElement: NodeID
  let head: NodeID
  let body: NodeID

  init(in tree: inout DOMTree, title: String = "title") throws {
    document = tree.createDocument(language: .html)
    doctype = tree.createDocumentType(name: "html", in: document)
    documentElement = try tree.createElement("html", in: document)
    head = try tree.createElement("head", in: document)
    body = try tree.createElement("body", in: document)
    let titleElement = try tree.createElement("title", in: document)
    try tree.append(doctype, to: document)
    try tree.append(documentElement, to: document)
    try tree.append(head, to: documentElement)
    try tree.append(titleElement, to: head)
    try tree.append(tree.createTextNode(title, in: document), to: titleElement)
    try tree.append(body, to: documentElement)
  }
}
