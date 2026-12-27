import JSNumerics

/// The garbage collector: a stop-the-world, non-moving mark-sweep.
///
/// Marking starts from the root stack, the persistent roots, and the keys of
/// every shape (shapes are never collected), and follows references with an
/// explicit worklist, never recursion, so a deep graph cannot overflow the
/// native stack. Sweeping frees every unmarked row onto its arena's free
/// list, drops dead atoms and BigInts from their tables, and clears weak references
/// whose targets died.
extension JSHeap {
  /// Collects if the policy says a collection is due. The owner calls this at
  /// safepoints, where every value it still needs is reachable from a root.
  public mutating func collectGarbageIfDue() {
    var tracer = NoHostTracer()
    collectGarbageIfDue(hostTracer: &tracer)
  }

  public mutating func collectGarbageIfDue(hostTracer: inout some HostTracer) {
    let threshold = max(policy.minimumAllocationsBetweenCollections, survivorsOfLastCollection)
    let allocated = cellsAllocatedSinceCollection + bigInts.allocatedSinceCollection
    if policy.collectsAtEverySafepoint || allocated >= threshold {
      collectGarbage(hostTracer: &hostTracer)
    }
  }

  /// Collects now. Every value not reachable from a root is freed.
  public mutating func collectGarbage() {
    var tracer = NoHostTracer()
    collectGarbage(hostTracer: &tracer)
  }

  /// Collects now, asking `hostTracer` what objects with host data keep
  /// alive.
  public mutating func collectGarbage(hostTracer: inout some HostTracer) {
    var worklist = rootStack
    worklist.append(contentsOf: persistentRoots.values)
    worklist.append(contentsOf: shapes.shapes.compactMap { $0.keys.last.map(Self.value(ofKey:)) })
    if let lengthKey { worklist.append(Self.value(ofKey: lengthKey)) }
    markReachable(from: &worklist, hostTracer: &hostTracer)
    while !internalSlots.isEmpty {
      worklist = valuesOfLiveEphemerons()
      if worklist.isEmpty { break }
      markReachable(from: &worklist, hostTracer: &hostTracer)
    }
    clearDeadWeakSlots()
    clearDeadWeakReferences()
    sweep()
    collectionCount += 1
    cellsAllocatedSinceCollection = 0
    survivorsOfLastCollection =
      strings.liveCount + symbols.liveCount + bigInts.arena.liveCount + objects.liveCount
    bigInts.allocatedSinceCollection = 0
  }

  /// The cell a key refers to, as a value, or undefined for an index.
  static func value(ofKey key: PropertyKey) -> JSValue {
    switch key.storage {
    case .index: .undefined
    case .string(let string): .string(string)
    case .symbol(let symbol): .symbol(symbol)
    }
  }

  private mutating func markReachable(
    from worklist: inout [JSValue], hostTracer: inout some HostTracer
  ) {
    while let value = worklist.popLast() {
      if let string = value.string {
        _ = strings.mark(string.index)
      } else if let bigInt = value.bigInt {
        _ = bigInts.arena.mark(bigInt.index)
      } else if let symbol = value.symbol, symbols.mark(symbol.index) {
        if let description = symbols[symbol.index].description {
          worklist.append(.string(description))
        }
      } else if let object = value.object, objects.mark(object.index) {
        appendReferences(of: object, to: &worklist)
        if objects[object.index].hasHostData, let data = hostData[object.index] {
          var marker = HostMarker()
          hostTracer.trace(object, hostData: data, marker: &marker)
          worklist.append(contentsOf: marker.values)
        }
      }
    }
  }

  /// Whether `value` names a cell this collection did not mark.
  func isUnmarkedCell(_ value: JSValue) -> Bool {
    if let string = value.string { return !strings.isMarked(string.index) }
    if let symbol = value.symbol { return !symbols.isMarked(symbol.index) }
    if let bigInt = value.bigInt { return !bigInts.arena.isMarked(bigInt.index) }
    if let object = value.object { return !objects.isMarked(object.index) }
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
    var deadBigInts: [BigInteger] = []
    bigInts.arena.sweep(deadRow: .dead) { _, row in deadBigInts.append(row.value) }
    for value in deadBigInts { bigInts.table[value] = nil }
    // Only the rows with side-table entries are kept, since copying every
    // dead row into a growing array was a sizable part of a collection.
    var deadObjects: [(UInt32, ObjectRow)] = []
    objects.sweep(deadRow: .dead) { index, row in
      if row.holdsSideTables { deadObjects.append((index, row)) }
    }
    for (index, row) in deadObjects { releaseSideTables(of: row, index: index) }
    releaseDeadArrayBuffers()
  }
}
