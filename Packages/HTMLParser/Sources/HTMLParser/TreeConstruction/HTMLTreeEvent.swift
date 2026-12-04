/// One thing ``HTMLTreeBuilder`` asks its consumer to do to the tree.
///
/// Applying every event in order builds exactly the tree the WHATWG tree construction stage
/// (https://html.spec.whatwg.org/multipage/parsing.html#tree-construction) builds. The
/// consumer owns the nodes; the events name them with ``HTMLNodeID`` values.
public enum HTMLTreeEvent: Equatable, Sendable {
  /// Add these attributes to an existing element. They are the attributes of a repeated
  /// `<html>` or `<body>` start tag that the element did not already have.
  case addAttributes([HTMLTreeAttribute], element: HTMLNodeID)

  /// The element was removed from the stack of open elements: the parser has finished with
  /// its children. This is where the specification "finishes parsing the children" of an
  /// element. The element can still be named by later events (the `head` element when
  /// `<title>` follows `</head>`, a `form` as a ``HTMLElementDescription/formOwner``).
  case closeElement(HTMLNodeID)

  /// Create an element. It is not in the tree until an ``insert(_:into:)`` names it, and the
  /// adoption agency algorithm can insert it more than once.
  case createElement(HTMLNodeID, HTMLElementDescription)

  /// Create the template contents (a document fragment) of the `template` element that the
  /// preceding ``createElement(_:_:)`` created. What is parsed inside the template is
  /// inserted into this node, not into the element.
  case createTemplateContents(HTMLNodeID, template: HTMLNodeID)

  /// The end of the document. It is the last event, and is produced exactly once.
  case finish

  /// Put an element into the tree. If it already has a parent, a ``remove(_:)`` came first.
  case insert(HTMLNodeID, into: HTMLInsertionPoint)

  /// Insert a new comment node.
  case insertComment(String, into: HTMLInsertionPoint)

  /// Append a document type node to the document. A missing name or identifier is the empty
  /// string, as in the DOM.
  case insertDocumentType(name: String, publicIdentifier: String, systemIdentifier: String)

  /// Insert a new processing instruction node.
  case insertProcessingInstruction(target: String, data: String, into: HTMLInsertionPoint)

  /// Insert text. If the node just before the insertion point is a text node, the text is
  /// appended to it; otherwise it becomes a new text node. Consecutive characters that go to
  /// the same place arrive as one event.
  case insertText(String, into: HTMLInsertionPoint)

  /// Move every child of the first node, in order, to the end of the second node's children
  /// (the adoption agency algorithm).
  case moveChildren(from: HTMLNodeID, into: HTMLNodeID)

  /// Detach an element from its parent.
  case remove(HTMLNodeID)

  /// A `</script>` end tag closed this `script` element (HTML or SVG). A consumer that runs
  /// scripts prepares and runs it now, before asking for the next event: the builder has not
  /// read past the end tag. The ``closeElement(_:)`` for the element came just before.
  case runScript(HTMLNodeID)

  /// Set the document's mode. Produced at most once, before any element is created; a
  /// document that never gets this event is in no-quirks mode.
  case setDocumentMode(HTMLDocumentMode)
}
