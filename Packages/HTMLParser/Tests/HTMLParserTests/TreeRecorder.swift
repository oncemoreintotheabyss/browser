import HTMLParser

/// Applies tree-construction events to a plain in-memory tree. It is the reference consumer
/// of ``HTMLTreeEvent``: what a DOM-building consumer does, without a DOM.
struct TreeRecorder {
  enum Failure: Error {
    case alreadyInserted
    case siblingNotInParent
    case unknownNode(HTMLNodeID)
  }

  let root = RecordedNode(.document)
  private(set) var documentMode = HTMLDocumentMode.noQuirks
  private(set) var isFinished = false
  private var nodes: [HTMLNodeID: RecordedNode]

  init() {
    nodes = [.document: root]
  }

  /// Runs `builder` to the end and returns the tree it asked for.
  static func record(_ builder: consuming HTMLTreeBuilder) throws -> TreeRecorder {
    var builder = builder
    var recorder = TreeRecorder()
    while let event = builder.nextEvent() {
      try recorder.apply(event)
    }
    return recorder
  }

  mutating func apply(_ event: HTMLTreeEvent) throws {
    switch event {
    case .addAttributes(let attributes, let id):
      try addAttributes(attributes, to: node(id))
    case .closeElement, .runScript:
      break
    case .createElement(let id, let description):
      nodes[id] = RecordedNode(.element(description))
    case .createTemplateContents(let id, let templateID):
      let contents = RecordedNode(.templateContents)
      nodes[id] = contents
      try node(templateID).templateContents = contents
    case .finish:
      isFinished = true
    case .insert(let id, let point):
      try insert(node(id), at: point)
    case .insertComment(let data, let point):
      try insert(RecordedNode(.comment(data)), at: point)
    case .insertDocumentType(let name, let publicIdentifier, let systemIdentifier):
      let kind = RecordedNode.Kind.documentType(
        name: name,
        publicIdentifier: publicIdentifier,
        systemIdentifier: systemIdentifier
      )
      root.insert(RecordedNode(kind), before: nil)
    case .insertProcessingInstruction(let target, let data, let point):
      try insert(RecordedNode(.processingInstruction(target: target, data: data)), at: point)
    case .insertText(let text, let point):
      try insertText(text, at: point)
    case .moveChildren(let source, let destination):
      try moveChildren(from: node(source), to: node(destination))
    case .remove(let id):
      try node(id).removeFromParent()
    case .setDocumentMode(let mode):
      documentMode = mode
    }
  }

  private func node(_ id: HTMLNodeID) throws -> RecordedNode {
    guard let node = nodes[id] else { throw Failure.unknownNode(id) }
    return node
  }

  private func insert(_ child: RecordedNode, at point: HTMLInsertionPoint) throws {
    // The contract: a node that is in the tree is removed before it is inserted again.
    if child.parent != nil { throw Failure.alreadyInserted }
    let parent = try node(point.parent)
    let sibling = try point.before.map(node)
    if let sibling, sibling.parent !== parent { throw Failure.siblingNotInParent }
    parent.insert(child, before: sibling)
  }

  private func insertText(_ text: String, at point: HTMLInsertionPoint) throws {
    let parent = try node(point.parent)
    let sibling = try point.before.map(node)
    let index = sibling.flatMap { sibling in parent.children.firstIndex { $0 === sibling } }
    let previousIndex = (index ?? parent.children.count) - 1
    if previousIndex >= 0, case .text(let existing) = parent.children[previousIndex].kind {
      parent.children[previousIndex].kind = .text(existing + text)
    } else {
      parent.insert(RecordedNode(.text(text)), before: sibling)
    }
  }

  private func moveChildren(from source: RecordedNode, to destination: RecordedNode) {
    let children = source.children
    source.children = []
    for child in children {
      destination.insert(child, before: nil)
    }
  }

  private func addAttributes(_ attributes: [HTMLTreeAttribute], to node: RecordedNode) {
    guard case .element(var description) = node.kind else { return }
    description.attributes += attributes
    node.kind = .element(description)
  }
}
