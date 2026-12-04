/// Every cell of one agent: its strings, symbols, and objects, the atom table,
/// the roots, and the garbage collector that decides when cells die.
///
/// `JSHeap` is noncopyable, and everything that reads or changes it takes it
/// `inout` or borrows it. A copy would duplicate every cell and fork the
/// graph, so the compiler refuses one; and exclusive access is checked at
/// compile time, so a heap confined to one agent costs nothing to keep there.
///
/// Allocation never collects. The collector runs only when the owner asks, at
/// a safepoint: see `collectGarbageIfDue()` and the package's `AGENT.md`.
public struct JSHeap: ~Copyable {
  var strings = CellArena<StringRow>()
  var symbols = CellArena<SymbolRow>()
  var atoms: [ContiguousArray<UInt16>: UInt32] = [:]
  var rootStack: [JSValue] = []
  var persistentRoots = SlotTable()
  var weakReferences = SlotTable()
  let policy: CollectionPolicy
  var cellsAllocatedSinceCollection = 0
  var survivorsOfLastCollection = 0
  var collectionCount = 0

  public init(policy: CollectionPolicy = .standard) {
    self.policy = policy
    let reusesRows = !policy.collectsAtEverySafepoint
    strings.reusesRows = reusesRows
    symbols.reusesRows = reusesRows
  }

  /// Counts a new cell toward the next collection.
  mutating func noteAllocation() {
    cellsAllocatedSinceCollection += 1
  }
}
