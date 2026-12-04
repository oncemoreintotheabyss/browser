/// A value the embedder keeps alive until it releases it.
public struct PersistentRoot: Hashable, Sendable {
  let slot: Int
}

/// A reference that does not keep its target alive. After a collection that
/// finds the target unreachable, the reference reads as nil.
public struct WeakReference: Hashable, Sendable {
  let slot: Int
}

/// The embedder's long-lived references into the heap: persistent roots,
/// which the collector marks, and weak references, which it clears.
extension JSHeap {
  public mutating func makePersistentRoot(_ value: JSValue) -> PersistentRoot {
    PersistentRoot(slot: persistentRoots.insert(value))
  }

  public func value(of root: PersistentRoot) -> JSValue {
    persistentRoots[root.slot]
  }

  public mutating func setValue(_ value: JSValue, of root: PersistentRoot) {
    persistentRoots[root.slot] = value
  }

  /// Releases the root. Using it afterwards is a programming error.
  public mutating func releasePersistentRoot(_ root: PersistentRoot) {
    persistentRoots.remove(root.slot)
  }

  public mutating func makeWeakReference(to target: JSValue) -> WeakReference {
    WeakReference(slot: weakReferences.insert(target))
  }

  /// The target, or nil once a collection has found it unreachable.
  public func target(of reference: WeakReference) -> JSValue? {
    let target = weakReferences[reference.slot]
    return target.isEmpty ? nil : target
  }

  /// Releases the reference. Using it afterwards is a programming error.
  public mutating func releaseWeakReference(_ reference: WeakReference) {
    weakReferences.remove(reference.slot)
  }
}
