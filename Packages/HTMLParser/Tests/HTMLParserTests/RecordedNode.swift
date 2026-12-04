import HTMLParser

/// A node of the plain in-memory tree that ``TreeRecorder`` builds from tree-construction
/// events.
final class RecordedNode {
  enum Kind {
    case comment(String)
    case document
    case documentType(name: String, publicIdentifier: String, systemIdentifier: String)
    case element(HTMLElementDescription)
    case processingInstruction(target: String, data: String)
    case templateContents
    case text(String)
  }

  var kind: Kind
  var children: [RecordedNode] = []
  weak var parent: RecordedNode?

  /// The template contents, when this is a `template` element.
  var templateContents: RecordedNode?

  init(_ kind: Kind) {
    self.kind = kind
  }

  /// Inserts `child` among the children, before `sibling` or at the end.
  func insert(_ child: RecordedNode, before sibling: RecordedNode?) {
    let index = sibling.flatMap { sibling in children.firstIndex { $0 === sibling } }
    children.insert(child, at: index ?? children.count)
    child.parent = self
  }

  func removeFromParent() {
    parent?.children.removeAll { $0 === self }
    parent = nil
  }
}
