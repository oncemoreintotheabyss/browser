import DOM
import HTMLParser

/// Applies the tree-construction events of one parse to a ``DocumentTree``.
///
/// It keeps the map from the parser's ``HTMLNodeID`` to the DOM's `NodeID`, and does what
/// the HTML standard assigns to element creation, insertion, and popping that the tree
/// builder leaves to its consumer: form owner association and the `selectedcontent` copy.
struct TreeEventApplier {
  /// The node document of every node this parse creates.
  let document: NodeID

  /// The node ``HTMLNodeID/document`` names: the document, or the fragment being parsed into.
  let root: NodeID

  /// The DOM node for each parser identifier, indexed by its raw value. The parser hands out
  /// identifiers densely and in increasing order, so an array is enough.
  private var nodes: [NodeID?]

  /// Elements the parser offered a form owner, waiting for the insertion that tells where
  /// they went.
  var pendingFormOwners: [NodeID: NodeID] = [:]

  /// Whether this parse has created a `selectedcontent` element. Until it has, there is
  /// nothing for an `option` or `select` to copy into, and the search is skipped.
  var hasCreatedSelectedContent = false

  /// The start tag line of each `script` element this parse created, by parser identifier.
  var scriptStartLines: [Int: Int] = [:]

  init(document: NodeID, root: NodeID) {
    self.document = document
    self.root = root
    nodes = [root]
  }

  /// The DOM node for a parser identifier. The parser only names nodes it created, so a
  /// missing one is a broken contract.
  func node(_ id: HTMLNodeID) -> NodeID {
    guard id.rawValue < nodes.count, let node = nodes[id.rawValue] else {
      preconditionFailure("HTMLTreeBuilder named a node it never created: \(id.rawValue)")
    }
    return node
  }

  mutating func remember(_ node: NodeID, as id: HTMLNodeID) {
    while nodes.count <= id.rawValue {
      nodes.append(nil)
    }
    nodes[id.rawValue] = node
  }

  mutating func apply(_ event: HTMLTreeEvent, to tree: inout DocumentTree) {
    switch event {
    case .addAttributes(let attributes, let element):
      addAttributes(attributes, to: node(element), in: &tree)
    case .closeElement(let id):
      close(node(id), in: &tree)
    case .createElement(let id, let description):
      createElement(id, description, in: &tree)
    case .createTemplateContents(let id, let template):
      createTemplateContents(id, template: node(template), in: &tree)
    case .finish:
      break
    case .insert(let id, let point):
      insert(node(id), at: point, in: &tree)
    case .insertComment(let data, let point):
      let comment = tree.dom.createComment(data, in: document)
      insertNew(comment, at: point, in: &tree)
    case .insertDocumentType(let name, let publicIdentifier, let systemIdentifier):
      insertDocumentType(name, publicIdentifier, systemIdentifier, in: &tree)
    case .insertProcessingInstruction(let target, let data, let point):
      insertProcessingInstruction(target: target, data: data, at: point, in: &tree)
    case .insertText(let text, let point):
      insertText(text, at: point, in: &tree)
    case .moveChildren(let source, let destination):
      moveChildren(from: node(source), into: node(destination), in: &tree)
    case .remove(let id):
      tree.dom.remove(node(id))
    case .runScript:
      // The caller hands the script to its ScriptElementHandling after this event.
      break
    case .setDocumentMode(let mode):
      tree.dom.setMode(NamespaceMapping.documentMode(mode), of: document)
    }
  }

  /// The line of a `script` element's start tag, for the script's error messages.
  func startLine(of script: HTMLNodeID) -> Int? { scriptStartLines[script.rawValue] }
}
