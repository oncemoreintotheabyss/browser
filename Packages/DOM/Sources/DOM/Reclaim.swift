/// Freeing the nodes nothing can reach any more, so their rows can hold new
/// nodes. The tree cannot know on its own which removed nodes a script still
/// holds; whoever does (the JavaScript bindings, asked by the garbage
/// collector) names the nodes to keep. See the package's `AGENT.md`, "How the
/// JavaScript engine holds nodes", for the protocol.
extension DOMTree {
  /// Frees every node that cannot be reached from `roots`, and returns how
  /// many it freed.
  ///
  /// A node is kept when it is in the same tree as a kept node (every node of
  /// a tree reaches every other through parents and children), when it is the
  /// node document of a kept node, when it is the template contents or the
  /// host of a kept node, or when it is the inert template document of a kept
  /// document. Documents are not kept for being documents: pass the ones to
  /// keep.
  ///
  /// Every `NodeID` of a freed node becomes invalid (see ``isValid(_:)``), and
  /// its row is reused for a node created later. Change records taken before
  /// may name freed nodes.
  @discardableResult
  public mutating func reclaim(keeping roots: some Sequence<NodeID>) -> Int {
    let isLive = liveRows(from: roots.map(checkedRow(of:)))
    var freed = 0
    for row in 0..<UInt32(rows.count) where !isLive[Int(row)] {
      guard rows[Int(row)].document != NodeID.noRow else { continue }
      free(row)
      freed += 1
    }
    return freed
  }

  /// Which rows hold nodes reachable from the nodes in `roots`.
  private func liveRows(from roots: [UInt32]) -> [Bool] {
    var isLive = [Bool](repeating: false, count: rows.count)
    var pending = roots
    while let next = pending.popLast() {
      var root = next
      while rows[Int(root)].parent != NodeID.noRow { root = rows[Int(root)].parent }
      guard !isLive[Int(root)] else { continue }
      var link = root
      while link != NodeID.noRow {
        isLive[Int(link)] = true
        for other in reachedOutsideTheTree(from: link) where !isLive[Int(other)] {
          pending.append(other)
        }
        link = followingLink(link, within: root)
      }
    }
    return isLive
  }

  /// The nodes `row` reaches other than through its tree: its node document,
  /// its template contents or host, and a document's inert template document.
  private func reachedOutsideTheTree(from row: UInt32) -> [UInt32] {
    let stored = rows[Int(row)]
    var reached = [stored.document]
    switch stored.kind {
    case .document:
      let inert = documents[Int(stored.payload)].inertTemplateDocument
      if inert != NodeID.noRow { reached.append(inert) }
    case .documentFragment:
      if let host = hostsByFragment[row] { reached.append(host) }
    case .element:
      if stored.hasTemplateContents, let contents = templateContentsByTemplate[row] {
        reached.append(contents)
      }
    case .cdataSection, .comment, .documentType, .processingInstruction, .text:
      break
    }
    return reached
  }

  /// Frees the node in `row`: forgets its data, makes every `NodeID` of it
  /// invalid, and offers the row for reuse.
  private mutating func free(_ row: UInt32) {
    let stored = rows[Int(row)]
    forgetData(of: row)
    // A row whose generation would reach the largest value is retired rather
    // than reused, so no generation is ever handed out twice.
    let generation = stored.generation + 1
    rows[Int(row)] = NodeRow(
      document: NodeID.noRow,
      payload: stored.payload,
      kind: stored.kind,
      generation: generation
    )
    if generation != UInt16.max {
      freeRows[stored.kind.storage].append(row)
      freeRowCount += 1
    }
  }

  /// Empties the side data of the node in `row`, so freed strings and
  /// attribute lists are released, and takes it out of the indexes.
  private mutating func forgetData(of row: UInt32) {
    let stored = rows[Int(row)]
    let payload = Int(stored.payload)
    switch stored.kind {
    case .cdataSection, .comment, .text:
      characterData[payload] = ""
    case .document:
      documents[payload] = DocumentRecord(language: .xml, contentType: "")
    case .documentFragment:
      hostsByFragment[row] = nil
    case .documentType:
      documentTypes[payload] = DocumentTypeRecord(name: "", publicID: "", systemID: "")
    case .element:
      let id = attributeSlots(ofElementAt: payload).first {
        $0.localName == "id" && $0.namespace == nil
      }
      indexIDChange(of: node(atRow: row), localName: "id", namespace: nil, from: id?.value, to: nil)
      detachAttributeNodes(of: node(atRow: row))
      removeAttributeSlots(ofElementAt: payload)
      elements[payload] = ElementRecord(namespace: nil, prefix: nil, localName: "")
      templateContentsByTemplate[row] = nil
    case .processingInstruction:
      characterData[payload] = ""
      processingInstructionTargets[row] = nil
    }
  }

  /// A freed row that can hold a new node of `kind`, made ready for it in
  /// `document` (nil for a new document), or nil when there is none.
  mutating func reuseRow(kind: NodeKind, document: NodeID?) -> NodeID? {
    // One integer to test, so building a tree that never had nodes reclaimed
    // pays almost nothing for reuse.
    guard freeRowCount > 0 else { return nil }
    let storage = kind.storage
    guard let row = freeRows[storage].popLast() else { return nil }
    freeRowCount -= 1
    let stored = rows[Int(row)]
    rows[Int(row)] = NodeRow(
      document: document.map { self.row(of: $0).document } ?? row,
      payload: stored.payload,
      kind: kind,
      generation: stored.generation
    )
    return node(atRow: row)
  }
}

extension NodeKind {
  /// Which side array holds the data of nodes of this kind, as an index into
  /// the tree's free lists: a freed row is reused for a node whose data lives
  /// in the same array, so its slot there is reused too.
  var storage: Int {
    switch self {
    case .cdataSection, .comment, .processingInstruction, .text: 0
    case .document: 1
    case .documentFragment: 2
    case .documentType: 3
    case .element: 4
    }
  }

  /// How many values ``storage`` takes.
  static let storageCount = 5
}
