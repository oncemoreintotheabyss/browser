/// The change log: a list of ``DOMChange``s that the tree's owner turns on,
/// then drains whenever it wants to know what changed. The tree never calls
/// out, so it stays a `Sendable` value.
///
/// While recording is off, which is how a tree starts, each mutation pays one
/// test of a flag and nothing else.
extension DOMTree {
  /// Whether mutations are being recorded.
  public var isRecordingChanges: Bool {
    recordsChanges
  }

  /// Starts recording every mutation from now on.
  public mutating func startRecordingChanges() {
    recordsChanges = true
  }

  /// Stops recording. What was recorded stays until it is taken.
  public mutating func stopRecordingChanges() {
    recordsChanges = false
  }

  /// The changes recorded since the last call, oldest first, and an empty log.
  public mutating func takeChanges() -> [DOMChange] {
    defer { changes = [] }
    return changes
  }

  /// Records that the attribute with this name changed from `oldValue`, which
  /// is nil when it was added. Every attribute mutation ends here.
  mutating func attributeSet(
    _ element: NodeID,
    localName: String,
    namespace: String?,
    oldValue: String?
  ) {
    mutationCount &+= 1
    guard recordsChanges else { return }
    changes.append(
      .attributeSet(element, localName: localName, namespace: namespace, oldValue: oldValue)
    )
  }

  /// Records that `attribute` was removed from `element`.
  mutating func attributeRemoved(_ attribute: Attribute, from element: NodeID) {
    mutationCount &+= 1
    guard recordsChanges else { return }
    changes.append(
      .attributeRemoved(
        element,
        localName: attribute.localName,
        namespace: attribute.namespace,
        oldValue: attribute.value
      )
    )
  }
}
