/// The garbage collector: a stop-the-world, non-moving mark-sweep.
///
/// Marking starts from the root stack and the persistent roots, and follows
/// references with an explicit worklist, never recursion, so a deep graph
/// cannot overflow the native stack. Sweeping frees every unmarked row onto
/// its arena's free list, drops dead atoms from the atom table, and clears
/// weak references whose targets died.
extension JSHeap {
  /// Collects if the policy says a collection is due. The owner calls this at
  /// safepoints, where every value it still needs is reachable from a root.
  public mutating func collectGarbageIfDue() {
    let threshold = max(policy.minimumAllocationsBetweenCollections, survivorsOfLastCollection)
    if policy.collectsAtEverySafepoint || cellsAllocatedSinceCollection >= threshold {
      collectGarbage()
    }
  }

  /// Collects now. Every value not reachable from a root is freed.
  public mutating func collectGarbage() {
    var worklist = rootStack
    worklist.append(contentsOf: persistentRoots.values)
    markReachable(from: &worklist)
    clearDeadWeakReferences()
    sweep()
    collectionCount += 1
    cellsAllocatedSinceCollection = 0
    survivorsOfLastCollection = strings.liveCount + symbols.liveCount
  }

  private mutating func markReachable(from worklist: inout [JSValue]) {
    while let value = worklist.popLast() {
      if let string = value.string {
        _ = strings.mark(string.index)
      } else if let symbol = value.symbol, symbols.mark(symbol.index) {
        if let description = symbols[symbol.index].description {
          worklist.append(.string(description))
        }
      }
    }
  }

  /// Whether `value` names a cell this collection did not mark.
  func isUnmarkedCell(_ value: JSValue) -> Bool {
    if let string = value.string { return !strings.isMarked(string.index) }
    if let symbol = value.symbol { return !symbols.isMarked(symbol.index) }
    return false
  }

  private mutating func clearDeadWeakReferences() {
    for slot in weakReferences.values.indices where isUnmarkedCell(weakReferences.values[slot]) {
      weakReferences.clearValue(at: slot)
    }
  }

  private mutating func sweep() {
    var deadAtoms: [ContiguousArray<UInt16>] = []
    strings.sweep(deadRow: .dead) { _, row in
      if row.isAtom { deadAtoms.append(row.units) }
    }
    for units in deadAtoms { atoms[units] = nil }
    symbols.sweep(deadRow: .dead)
  }
}
