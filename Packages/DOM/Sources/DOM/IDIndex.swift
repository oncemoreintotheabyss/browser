/// The index from ID to the elements that have it, which lets
/// ``DOMTree/element(withID:in:)`` look at a few candidates instead of walking
/// the tree.
///
/// It lists every element of the tree with a given ID, wherever it is: in any
/// document, in template contents, or in no tree at all. Insertion and removal
/// never touch it; only attribute changes and copies do. A lookup keeps the
/// candidates inside the root and picks the first in tree order.
extension DOMTree {
  /// Updates the index for a change to an attribute of `element` from
  /// `oldValue` to `newValue`, where nil means absent. Every attribute change
  /// passes through here.
  ///
  /// https://dom.spec.whatwg.org/#concept-id
  mutating func indexIDChange(
    of element: NodeID,
    localName: String,
    namespace: String?,
    from oldValue: String?,
    to newValue: String?
  ) {
    // Counting first is cheaper than comparing strings.
    guard localName.utf8.count == 2, localName == "id", namespace == nil else { return }
    if let oldValue, !oldValue.isEmpty {
      elementsByID[oldValue]?.removeAll { $0 == element.row }
      if elementsByID[oldValue]?.isEmpty == true { elementsByID[oldValue] = nil }
    }
    if let newValue, !newValue.isEmpty {
      elementsByID[newValue, default: []].append(element.row)
    }
  }

  /// Adds a new element whose attributes were copied from another to the index.
  mutating func indexID(ofCopy element: NodeID) {
    guard let id = id(of: element) else { return }
    elementsByID[id, default: []].append(element.row)
  }

  /// The first element in tree order among the descendants of `root` whose ID
  /// is `id`, from the index.
  func indexedElement(withID id: String, in root: NodeID) -> NodeID? {
    guard let candidates = elementsByID[id] else { return nil }
    var first: NodeID?
    for row in candidates {
      let candidate = NodeID(row: row)
      guard candidate != root, contains(candidate, within: root) else { continue }
      guard let current = first else {
        first = candidate
        continue
      }
      if compareDocumentPosition(of: current, with: candidate).contains(.preceding) {
        first = candidate
      }
    }
    return first
  }
}
