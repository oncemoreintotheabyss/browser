/// Every node of a group of documents that can exchange nodes.
///
/// A `DOMTree` owns its nodes; a ``NodeID`` names one of them. Everything about
/// a node is asked of the tree: `tree.kind(of: node)`, `tree.parent(of: node)`.
/// The tree holds any number of documents, and nodes that are in no document at
/// all, so that moving a node from one document to another never changes its
/// `NodeID`.
///
/// `DOMTree` is a value. Changing it needs exclusive access, and a copy is a
/// snapshot that later changes to the original do not disturb, so a copy can be
/// read on another thread while the original keeps changing.
///
/// Nodes are created for a document: every creation method takes it as `in:`.
/// Any node can be passed there, and stands for its node document.
///
/// Passing a `NodeID` to a tree that did not make it is a programming error.
public struct DOMTree: Sendable {
  @usableFromInline var rows: ContiguousArray<NodeRow> = []
  var documents: ContiguousArray<DocumentRecord> = []
  var documentTypes: ContiguousArray<DocumentTypeRecord> = []
  var elements: ContiguousArray<ElementRecord> = []
  /// The attributes of every element, each element's together, in order.
  /// See `AttributeSlots.swift`.
  var attributeSlots: ContiguousArray<Attribute> = []
  /// How many of `attributeSlots` belong to no element.
  var unusedAttributeSlotCount = 0
  /// Every `Attr` node anyone has asked for. See `AttributeNode.swift`.
  var attributeNodes: ContiguousArray<AttributeNodeRecord> = []
  /// The attached `Attr` nodes of each element that has any. See
  /// `AttributeNodeOwnership.swift`.
  var attributeNodesByElement: [NodeID: [AttributeNodeID]] = [:]
  var characterData: ContiguousArray<String> = []
  /// Keyed by the processing instruction's row. Processing instructions are
  /// rare, so their targets do not earn a column of their own.
  var processingInstructionTargets: [UInt32: String] = [:]
  /// The row of each HTML `template`'s template contents, keyed by the
  /// template's row. Templates are rare, like processing instructions.
  var templateContentsByTemplate: [UInt32: UInt32] = [:]
  /// The inverse: each template contents' host, keyed by the fragment's row.
  var hostsByFragment: [UInt32: UInt32] = [:]
  /// The domain of each origin that has one, keyed by the identity its
  /// documents share. See `OriginDomain.swift`.
  var originDomains: [OriginIdentity: String] = [:]
  /// Rows that `reclaim(keeping:)` freed, one list per side array (see
  /// `NodeKind.storage`), for new nodes to reuse.
  var freeRows = [[UInt32]](repeating: [], count: NodeKind.storageCount)
  /// How many rows `freeRows` holds in all.
  var freeRowCount = 0
  /// The rows of the elements that have each ID. See `IDIndex.swift`.
  var elementsByID: [String: [UInt32]] = [:]
  /// Whether mutations are appended to `changes`. Off until the owner asks.
  var recordsChanges = false
  /// The change log, oldest first. See `ChangeLog.swift`.
  var changes: [DOMChange] = []
  /// How many insertions, removals, attribute changes, and character data
  /// changes the tree has had, recording on or off: a reader that keeps
  /// something it computed from the tree knows it is stale once this moved.
  public internal(set) var mutationCount: UInt64 = 0
  /// Which tree this is, for a reader given one tree after another: a count
  /// only compares with another of the same tree's.
  public let identity = TreeIdentity()

  /// Creates a tree with no nodes.
  public init() {}

  /// The stored row of `node`. Every read of a node a caller named goes
  /// through here, and stops the program when `node` was reclaimed.
  @inlinable
  func row(of node: NodeID) -> NodeRow {
    let row = rows[Int(node.row)]
    precondition(row.generation == node.generation, "a NodeID of a reclaimed node was used")
    return row
  }

  /// The row number of `node`, for walks that start from a node a caller
  /// named and then follow stored links. Checked like ``row(of:)``.
  @inlinable
  func checkedRow(of node: NodeID) -> UInt32 {
    precondition(
      rows[Int(node.row)].generation == node.generation,
      "a NodeID of a reclaimed node was used"
    )
    return node.row
  }

  /// The node stored in `row`. Every `NodeID` made from a stored row number
  /// goes through here.
  @inlinable
  func node(atRow row: UInt32) -> NodeID {
    NodeID(row: row, generation: rows[Int(row)].generation)
  }

  /// Whether `node` names a node of this tree that has not been reclaimed.
  /// The JavaScript bindings and anything else that keeps `NodeID`s across a
  /// call to ``reclaim(keeping:)`` can ask this before reading.
  public func isValid(_ node: NodeID) -> Bool {
    guard Int(node.row) < rows.count else { return false }
    let row = rows[Int(node.row)]
    return row.generation == node.generation && row.document != NodeID.noRow
  }

  /// The node a stored link names, or nil when the link is empty.
  @inlinable
  func node(atLink link: UInt32) -> NodeID? {
    link == NodeID.noRow ? nil : node(atRow: link)
  }

  /// What kind of node `node` is.
  @inlinable
  public func kind(of node: NodeID) -> NodeKind {
    row(of: node).kind
  }

  /// The node document of `node`: the document it was created for or was last
  /// adopted into. A document's node document is itself.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-document
  @inlinable
  public func nodeDocument(of node: NodeID) -> NodeID {
    self.node(atRow: row(of: node).document)
  }

  /// The `nodeName` of `node`: an element's qualified name (in uppercase for an
  /// HTML element in an HTML document), a doctype's name, a processing
  /// instruction's target, or a fixed string such as `#text`.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-nodename
  public func nodeName(of node: NodeID) -> String {
    switch kind(of: node) {
    case .cdataSection: "#cdata-section"
    case .comment: "#comment"
    case .document: "#document"
    case .documentFragment: "#document-fragment"
    case .documentType: name(of: node) ?? ""
    case .element: tagName(of: node) ?? ""
    case .processingInstruction: target(of: node) ?? ""
    case .text: "#text"
    }
  }

  /// Adds a row for a new node that is not in any tree yet.
  ///
  /// `document` may be any node; the new node's node document is that node's.
  /// Every `in:` parameter of the creation methods ends up here, so they all
  /// accept any node. Nil makes the new node its own node document, which is
  /// what a document is.
  mutating func addNode(kind: NodeKind, document: NodeID?, payload: Int = 0) -> NodeID {
    precondition(rows.count < Int(NodeID.noRow), "a DOMTree holds at most 2^32 - 1 nodes")
    let row = UInt32(rows.count)
    let documentRow = document.map { self.row(of: $0).document } ?? row
    rows.append(NodeRow(document: documentRow, payload: UInt32(payload), kind: kind))
    return node(atRow: row)
  }
}
