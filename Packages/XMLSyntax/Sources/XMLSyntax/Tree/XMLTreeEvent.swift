/// One thing ``XMLTreeBuilder`` asks its consumer to do to the tree, in the shape of
/// HTMLParser's `HTMLTreeEvent`, so DocumentParser applies both alike.
///
/// Applying every event in order builds the document's tree. An XML document never moves a
/// node once inserted, so nodes are always appended to a parent.
public enum XMLTreeEvent: Equatable, Sendable {
  /// The element's end tag was read, or it was an empty-element tag: the parser has
  /// finished with its children.
  case closeElement(XMLNodeID)

  /// Create an element. It is not in the tree until the ``insert(_:into:)`` that follows.
  case createElement(XMLNodeID, XMLElementDescription)

  /// The end of the document. It is the last event, and is produced exactly once.
  case finish

  /// Append an element to a parent's children.
  case insert(XMLNodeID, into: XMLNodeID)

  /// Append a new CDATA section node.
  case insertCDATASection(String, into: XMLNodeID)

  /// Append a new comment node.
  case insertComment(String, into: XMLNodeID)

  /// Append a document type node to the document. A missing identifier is the empty string,
  /// as in the DOM.
  case insertDocumentType(name: String, publicIdentifier: String, systemIdentifier: String)

  /// Append a new processing instruction node.
  case insertProcessingInstruction(target: String, data: String, into: XMLNodeID)

  /// Append text to a parent: to its last child if that is a text node, or as a new text
  /// node. Text read in pieces, around entity references, arrives as one event. White space
  /// outside the root element makes no event: a document has no text children.
  case insertText(String, into: XMLNodeID)

  /// The end tag of this HTML or SVG `script` element was read, as the HTML Standard's XML
  /// parser section says scripts run (https://html.spec.whatwg.org/multipage/xhtml.html).
  /// A consumer that runs scripts prepares and runs it now, before asking for the next event.
  /// The ``closeElement(_:)`` for the element came just before.
  case runScript(XMLNodeID)
}
